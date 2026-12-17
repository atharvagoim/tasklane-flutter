import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/donut.dart';
import '../widgets/quick_add.dart';
import '../widgets/sheets.dart';
import '../widgets/task_card.dart';
import '../widgets/week_strip.dart';
import 'settings_screen.dart';
import 'shell.dart';

const _statuses = ['all', 'pending', 'completed', 'overdue', 'upcoming'];

class TasksView extends StatefulWidget {
  const TasksView({super.key, required this.shell});
  final ShellState shell;

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _status = 'all';
  String _priority = '';
  DateTime? _day;
  List<Task> _tasks = [];
  Map<String, dynamic>? _overview;
  Map<String, dynamic>? _user;
  Uint8List? _photo;
  int _page = 1;
  int _pages = 1;
  bool _loading = true;
  String? _error;
  int _request = 0; // only the reply to the latest request is shown

  Api get _api => widget.shell.api;

  @override
  void initState() {
    super.initState();
    widget.shell.changes.addListener(_load);
    _loadUser();
    _load();
  }

  @override
  void dispose() {
    widget.shell.changes.removeListener(_load);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _loadUser() async {
    try {
      final user = (await _api.get('/auth/me'))['user'] as Map<String, dynamic>;
      Uint8List? photo;
      if (user['avatarAt'] != null) photo = Uint8List.fromList(await _api.avatar());
      if (mounted) {
        setState(() {
          _user = user;
          _photo = photo;
        });
      }
    } catch (_) {
      // The default picture and no name; the list shows any connection error.
    }
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    final page = more ? _page + 1 : 1;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait([
        _api.get('/tasks', {
          'status': _status,
          if (_priority.isNotEmpty) 'priority': _priority,
          if (_search.text.trim().isNotEmpty) 'q': _search.text.trim(),
          if (_day != null) 'from': _day!.toUtc().toIso8601String(),
          if (_day != null) 'to': addDays(_day!, 1).toUtc().toIso8601String(),
          'page': '$page',
        }),
        _api.get('/tasks/overview'),
      ]);
      if (!mounted || request != _request) return;
      final tasks = (results[0]['tasks'] as List).map((t) => Task.fromJson(t as Map<String, dynamic>)).toList();
      setState(() {
        _tasks = more ? [..._tasks, ...tasks] : tasks;
        _page = page;
        _pages = results[0]['pages'] as int;
        _overview = results[1];
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted || request != _request) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _settings() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SettingsScreen(api: _api, onSignedOut: widget.shell.widget.onSignedOut)),
    );
    if (mounted) _loadUser();
  }

  Future<void> _alerts() async {
    final id = await showPanel<String>(context, UrgentList(deadlines: _overview!['deadlines'] as List));
    if (id != null) await widget.shell.viewById(id);
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final counts = _overview?['counts'] as Map<String, dynamic>?;
    final done = counts?['completed'] as int? ?? 0;
    final total = done + (counts?['pending'] as int? ?? 0);
    final alerts = (_overview?['deadlines'] as List?)?.length ?? 0;
    final name = (_user?['name'] as String? ?? '').trim().split(RegExp(r'\s+')).first;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 120),
        children: [
          Row(children: [
            InkWell(onTap: _settings, customBorder: const CircleBorder(), child: Avatar(photo: _photo)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Hello', style: TextStyle(fontSize: 13, color: c.muted)),
                Text(name.isEmpty ? '' : '$name!', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w600)),
              ]),
            ),
            Badge(
              isLabelVisible: alerts > 0,
              label: Text(alerts > 9 ? '9+' : '$alerts'),
              backgroundColor: const Color(0xFFB4321C),
              child: RoundButton('bell', label: 'Urgent tasks', onTap: _overview == null ? null : _alerts),
            ),
            RoundButton('settings', label: 'Settings', onTap: _settings),
          ]),
          const SizedBox(height: 22),
          if (total > 0) ...[
            Glass(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Progress', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Row(children: [
                  Donut(done: done, total: total),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(children: [
                      _stat('completed', lime, (done * 100 / total).round()),
                      _stat('pending', grey, 100 - (done * 100 / total).round()),
                    ]),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 20),
          ],
          QuickAdd(api: _api, aiEnabled: widget.shell.aiEnabled, onDraft: (draft) => widget.shell.edit(draft: draft)),
          const SizedBox(height: 22),
          WeekStrip(
            selected: _day,
            onPick: (day) {
              _day = day;
              _load();
            },
          ),
          const SizedBox(height: 14),
          _filters(c),
          const SizedBox(height: 10),
          SizedBox(
            height: 46,
            child: ListView(scrollDirection: Axis.horizontal, clipBehavior: Clip.none, children: [
              for (final s in _statuses)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Pill(
                    capitalize(s),
                    color: _status == s ? c.solid : c.glass,
                    textColor: _status == s ? c.onSolid : c.ink,
                    onTap: () {
                      _status = s;
                      _load();
                    },
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[
            Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: c.danger)),
            TextButton(onPressed: _load, child: const Text('Try again')),
          ],
          for (final task in _tasks)
            Padding(
              key: ValueKey(task.id),
              padding: const EdgeInsets.only(bottom: 10),
              child: TaskCard(
                task: task,
                onOpen: () => widget.shell.view(task),
                onToggle: () => widget.shell.toggle(task),
                onAsk: widget.shell.aiEnabled ? () => widget.shell.ask(task) : null,
              ),
            ),
          if (_loading && _tasks.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
          if (!_loading && _tasks.isEmpty && _error == null)
            Padding(
              padding: const EdgeInsets.all(28),
              child: Text(_day != null ? 'Nothing to show for this day.' : 'No tasks here yet.',
                  textAlign: TextAlign.center, style: TextStyle(color: c.muted)),
            ),
          if (_page < _pages) Center(child: Pill('Load more', color: c.glass, onTap: _loading ? null : () => _load(more: true))),
        ],
      ),
    );
  }

  Widget _stat(String status, Color dot, int percent) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          _status = status;
          _day = null;
          _load();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            CircleAvatar(radius: 5.5, backgroundColor: dot),
            const SizedBox(width: 8),
            Expanded(child: Text(capitalize(status), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500))),
            Text('$percent%', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
          ]),
        ),
      );

  Widget _filters(Palette c) {
    final border = OutlineInputBorder(borderRadius: BorderRadius.circular(99), borderSide: BorderSide(color: c.edge));
    return Row(children: [
      Expanded(
        child: TextField(
          controller: _search,
          maxLength: 100,
          onChanged: (_) {
            _debounce?.cancel();
            _debounce = Timer(const Duration(milliseconds: 350), _load);
          },
          decoration: InputDecoration(
            counterText: '',
            hintText: 'Search tasks',
            fillColor: c.glass,
            enabledBorder: border,
            prefixIcon: Padding(
              padding: const EdgeInsets.all(13),
              child: SvgPicture.string(
                '<svg viewBox="0 0 24 24" fill="none" stroke="#7d8ba3" stroke-width="2" stroke-linecap="round"><circle cx="11" cy="11" r="6.5"/><path d="M16 16l4.5 4.5"/></svg>',
                width: 20,
                height: 20,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 8),
      PopupMenuButton<String>(
        tooltip: 'Filter by priority',
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        onSelected: (v) {
          _priority = v == 'any' ? '' : v;
          _load();
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'any', child: Text('Any priority')),
          for (final p in priorities.reversed) PopupMenuItem(value: p, child: Text(capitalize(p))),
        ],
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: c.glass, borderRadius: BorderRadius.circular(99), border: Border.all(color: c.edge)),
          child: Row(children: [
            Text(_priority.isEmpty ? 'Any priority' : capitalize(_priority)),
            const Icon(Icons.keyboard_arrow_down),
          ]),
        ),
      ),
    ]);
  }
}
