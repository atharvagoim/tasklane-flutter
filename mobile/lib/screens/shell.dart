import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/ask_ai.dart';
import '../widgets/sheets.dart';
import 'calendar_view.dart';
import 'tasks_view.dart';

/// Tasks and Calendar with the floating bar, plus the task actions both of them use.
class Shell extends StatefulWidget {
  const Shell({super.key, required this.api, required this.onSignedOut});
  final Api api;
  final VoidCallback onSignedOut;

  @override
  State<Shell> createState() => ShellState();
}

class ShellState extends State<Shell> {
  int _tab = 0;
  bool aiEnabled = false;

  /// Goes up after every change, so both views reload.
  final changes = ValueNotifier(0);

  Api get api => widget.api;

  @override
  void initState() {
    super.initState();
    _checkAi();
  }

  @override
  void dispose() {
    changes.dispose();
    super.dispose();
  }

  Future<void> _checkAi() async {
    try {
      final enabled = (await api.get('/ai/status'))['enabled'] == true;
      if (mounted) setState(() => aiEnabled = enabled);
    } on ApiException {
      // AI buttons stay hidden.
    }
  }

  void changed() => changes.value++;

  Future<bool> edit({Task? task, Map<String, dynamic>? draft}) async {
    final saved = await showPanel<bool>(context, TaskEditor(api: api, aiEnabled: aiEnabled, task: task, draft: draft));
    if (saved == true && mounted) changed();
    return saved == true;
  }

  void ask(Task task) => showPanel<void>(context, AskAi(api: api, task: task));

  Future<void> toggle(Task task) async {
    HapticFeedback.lightImpact();
    try {
      await api.patch('/tasks/${task.id}', {'completed': !task.completed});
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
    if (mounted) changed();
  }

  Future<void> view(Task task) async {
    final next = await showPanel<String>(context, TaskPreview(task: task, aiEnabled: aiEnabled));
    if (!mounted) return;
    switch (next) {
      case 'toggle':
        await toggle(task);
      case 'edit':
        await edit(task: task);
      case 'ask':
        ask(task);
      case 'delete':
        if (await confirm(context, 'Delete this task?', '“${task.title}” and its AI chat will be deleted. This cannot be undone.', 'Delete')) {
          try {
            await api.delete('/tasks/${task.id}');
          } on ApiException catch (e) {
            if (mounted) showMessage(context, e);
          }
          if (mounted) changed();
        }
    }
  }

  Future<void> viewById(String id) async {
    try {
      final task = Task.fromJson((await api.get('/tasks/$id'))['task'] as Map<String, dynamic>);
      if (mounted) await view(task);
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    Widget item(String icon, String label, int tab) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Material(
            color: _tab == tab ? lime : c.glass,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: RoundButton(icon, label: label, size: 58, iconColor: _tab == tab ? night : c.ink, onTap: () => setState(() => _tab = tab)),
          ),
        );
    return AnnotatedRegion(
      value: c.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Sky(
        child: Scaffold(
          resizeToAvoidBottomInset: false,
          body: SafeArea(
            bottom: false,
            child: IndexedStack(index: _tab, children: [TasksView(shell: this), CalendarView(shell: this)]),
          ),
          floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
          floatingActionButton: MediaQuery.viewInsetsOf(context).bottom > 0
              ? null
              : Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: c.paper.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: c.edge),
                    boxShadow: const [BoxShadow(color: Color(0x331E2D5A), blurRadius: 30, offset: Offset(0, 10))],
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    item('home', 'Tasks', 0),
                    RoundButton('plus', label: 'New task', color: blue, size: 64, onTap: () => edit()),
                    item('calendar', 'Calendar', 1),
                  ]),
                ),
        ),
      ),
    );
  }
}
