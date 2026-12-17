import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';

/// Creates or edits a task. Resolves to true when something was saved or deleted.
class TaskEditor extends StatefulWidget {
  const TaskEditor({super.key, required this.api, required this.aiEnabled, this.task, this.draft});
  final Api api;
  final bool aiEnabled;
  final Task? task;
  final Map<String, dynamic>? draft;

  @override
  State<TaskEditor> createState() => _TaskEditorState();
}

class _TaskEditorState extends State<TaskEditor> {
  final _form = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title ?? widget.draft?['title'] as String?);
  late final _description = TextEditingController(text: widget.task?.description ?? widget.draft?['description'] as String?);
  late String _priority = widget.task?.priority ?? widget.draft?['priority'] as String? ?? 'medium';
  late DateTime _due = widget.task?.dueAt ?? widget.draft?['dueAt'] as DateTime? ?? _tomorrow();
  String? _previous; // the description before AI replaced it
  bool _busy = false;
  bool _writing = false;

  static DateTime _tomorrow() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + 1, 18);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(context: context, initialDate: _due, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (date != null && mounted) setState(() => _due = DateTime(date.year, date.month, date.day, _due.hour, _due.minute));
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(_due));
    if (time != null && mounted) setState(() => _due = DateTime(_due.year, _due.month, _due.day, time.hour, time.minute));
  }

  Future<void> _write() async {
    final title = _title.text.trim();
    if (title.isEmpty) return showMessage(context, 'Write a title first, so AI knows what the task is about');
    setState(() => _writing = true);
    try {
      final result = await widget.api.post('/ai/describe', {'title': title, 'description': _description.text.trim()});
      if (!mounted) return;
      _previous = _description.text;
      _description.text = result['description'] as String;
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    } finally {
      if (mounted) setState(() => _writing = false);
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showMessage(context, e);
      }
    }
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    final body = {
      'title': _title.text.trim(),
      'description': _description.text.trim(),
      'priority': _priority,
      'dueAt': _due.toUtc().toIso8601String(),
    };
    _run(() async {
      final task = widget.task;
      task == null ? await widget.api.post('/tasks', body) : await widget.api.patch('/tasks/${task.id}', body);
    });
  }

  Future<void> _delete() async {
    final task = widget.task!;
    if (await confirm(context, 'Delete this task?', '“${task.title}” and its AI chat will be deleted. This cannot be undone.', 'Delete') && mounted) {
      await _run(() => widget.api.delete('/tasks/${task.id}'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = MaterialLocalizations.of(context);
    final c = Palette.of(context);
    final task = widget.task;
    return Form(
      key: _form,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        PanelTitle(task == null ? 'New task' : 'Edit task'),
        if (task != null && task.postponeCount >= 3)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Glass(
              color: const Color(0x33F2B632),
              child: Text('Postponed ${task.postponeCount} times. Try ten minutes on the smallest part, make the title one clear action, or drop it.'),
            ),
          ),
        Labelled(
          'Title',
          TextFormField(
            controller: _title,
            maxLength: 150,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(counterText: ''),
            validator: (v) => v!.trim().isEmpty ? 'Enter a title' : null,
          ),
        ),
        Labelled(
          'Description',
          TextFormField(
            controller: _description,
            readOnly: _writing,
            maxLength: 2000,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(counterText: ''),
          ),
          action: !widget.aiEnabled
              ? null
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (_previous != null)
                    TextButton(
                      onPressed: () => setState(() {
                        _description.text = _previous!;
                        _previous = null;
                      }),
                      child: const Text('Undo'),
                    ),
                  Pill(_writing ? 'Writing…' : 'Generate', icon: 'spark', color: lime, height: 34, onTap: _writing ? null : _write),
                ]),
        ),
        Labelled(
          'Priority',
          Row(children: [
            for (final p in priorities.reversed) ...[
              Expanded(
                child: Pill(
                  capitalize(p),
                  color: _priority == p ? c.solid : c.mist,
                  textColor: _priority == p ? c.onSolid : c.ink,
                  onTap: () => setState(() => _priority = p),
                ),
              ),
              if (p != 'low') const SizedBox(width: 8),
            ],
          ]),
        ),
        Labelled(
          'Due date and time',
          Row(children: [
            Expanded(flex: 3, child: Pill(l.formatMediumDate(_due), icon: 'calendar', onTap: _pickDate)),
            const SizedBox(width: 8),
            Expanded(flex: 2, child: Pill(l.formatTimeOfDay(TimeOfDay.fromDateTime(_due)), onTap: _pickTime)),
          ]),
        ),
        const SizedBox(height: 4),
        Pill(task == null ? 'Create task' : 'Save changes', color: blue, height: 52, wide: true, onTap: _busy ? null : _save),
        if (task != null) ...[
          const SizedBox(height: 8),
          Pill('Delete task', textColor: c.danger, wide: true, onTap: _busy ? null : _delete),
        ],
      ]),
    );
  }
}

/// A read-only look at one task. Resolves to what the user wants to do next.
class TaskPreview extends StatelessWidget {
  const TaskPreview({super.key, required this.task, required this.aiEnabled});
  final Task task;
  final bool aiEnabled;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final status = task.completed ? 'Completed' : (task.overdue ? 'Overdue' : 'Upcoming');
    Widget badge(String text, Color background, Color color) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(99)),
          child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 13)),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      PanelTitle(task.title),
      Wrap(spacing: 8, children: [
        badge('${capitalize(task.priority)} priority', priorityDot(task.priority).withValues(alpha: 0.2), priorityInk(task.priority, c)),
        badge(status, task.completed ? lime : c.mist, task.completed ? night : c.ink),
      ]),
      const SizedBox(height: 14),
      Text(formatDue(context, task.dueAt)),
      if (task.description.isNotEmpty) ...[const SizedBox(height: 12), Text(task.description, style: const TextStyle(height: 1.5))],
      const SizedBox(height: 20),
      Pill(task.completed ? 'Reopen task' : 'Mark as done', icon: 'check', color: blue, wide: true, onTap: () => Navigator.pop(context, 'toggle')),
      const SizedBox(height: 10),
      Row(children: [
        Pill('Edit', icon: 'edit', color: c.solid, textColor: c.onSolid, onTap: () => Navigator.pop(context, 'edit')),
        const SizedBox(width: 8),
        if (aiEnabled) Pill('Ask AI', icon: 'spark', color: lime, onTap: () => Navigator.pop(context, 'ask')),
        const Spacer(),
        RoundButton('trash', label: 'Delete task', color: c.mist, iconColor: c.danger, onTap: () => Navigator.pop(context, 'delete')),
      ]),
    ]);
  }
}

/// Overdue tasks and tasks due within a day. Resolves to the picked task's id.
class UrgentList extends StatelessWidget {
  const UrgentList({super.key, required this.deadlines});
  final List<dynamic> deadlines;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final items = [
      for (final d in deadlines)
        (id: d['_id'] as String, title: d['title'] as String, due: DateTime.parse(d['dueAt'] as String).toLocal()),
    ];
    final now = DateTime.now();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      const PanelTitle('Urgent tasks'),
      if (items.isEmpty) Text('Nothing urgent. You’re all caught up.', style: TextStyle(color: c.muted)),
      for (final late in [true, false])
        if (items.any((i) => i.due.isBefore(now) == late)) ...[
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 6),
            child: Text(late ? 'Overdue' : 'Due in the next 24 hours', style: TextStyle(color: c.muted, fontWeight: FontWeight.w600, fontSize: 13)),
          ),
          for (final i in items.where((i) => i.due.isBefore(now) == late))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Glass(
                radius: 18,
                color: c.mist,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                onTap: () => Navigator.pop(context, i.id),
                child: Row(children: [
                  CircleAvatar(radius: 4.5, backgroundColor: priorityDot(late ? 'high' : 'low')),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(i.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(fromNow(i.due), style: TextStyle(fontSize: 13, color: c.muted)),
                    ]),
                  ),
                ]),
              ),
            ),
        ],
    ]);
  }
}
