import 'package:flutter/material.dart';

import '../api.dart';
import '../models.dart';
import '../theme.dart';
import 'shell.dart';

class CalendarView extends StatefulWidget {
  const CalendarView({super.key, required this.shell});
  final ShellState shell;

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  DateTime _selected = DateTime.now();
  late DateTime _month = DateTime(_selected.year, _selected.month);
  List<Task> _tasks = [];
  int _request = 0;

  @override
  void initState() {
    super.initState();
    widget.shell.changes.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.shell.changes.removeListener(_load);
    super.dispose();
  }

  /// Whole weeks, Monday first, that cover the month.
  List<DateTime> get _days {
    final start = addDays(_month, 1 - _month.weekday);
    final last = DateTime(_month.year, _month.month + 1, 0);
    final end = addDays(last, 7 - last.weekday);
    final days = <DateTime>[];
    for (var d = start; !d.isAfter(end); d = addDays(d, 1)) {
      days.add(d);
    }
    return days;
  }

  Future<void> _load() async {
    final request = ++_request;
    final days = _days;
    try {
      final data = await widget.shell.api.get('/tasks/calendar', {
        'from': days.first.toUtc().toIso8601String(),
        'to': addDays(days.last, 1).toUtc().toIso8601String(),
      });
      if (!mounted || request != _request) return;
      setState(() => _tasks = [for (final t in data['tasks'] as List) Task.fromJson(t as Map<String, dynamic>)]);
    } on ApiException catch (e) {
      if (mounted && request == _request) showMessage(context, e);
    }
  }

  void _show(DateTime month, DateTime selected) {
    final moved = month != _month;
    setState(() {
      _month = month;
      _selected = selected;
      if (moved) _tasks = [];
    });
    if (moved) _load();
  }

  List<Task> _on(DateTime day) => _tasks.where((t) => sameDay(t.dueAt, day)).toList();

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final due = _on(_selected);
    final done = due.where((t) => t.completed).length;
    final days = _days;
    const full = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 24, 14, 120),
      children: [
        const Text('Track your tasks', style: TextStyle(fontSize: 27, fontWeight: FontWeight.w600)),
        Text('Pick a day to see what is due', style: TextStyle(color: c.muted)),
        const SizedBox(height: 22),
        Glass(
          color: c.calendar,
          radius: 30,
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
          child: Column(children: [
            Row(children: [
              const SizedBox(width: 10),
              Expanded(child: Text('${months[_month.month - 1]} ${_month.year}', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w600))),
              for (final (icon, step) in [('left', -1), ('right', 1)])
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: RoundButton(icon, label: step < 0 ? 'Previous month' : 'Next month', color: c.glass, onTap: () {
                    final next = DateTime(_month.year, _month.month + step);
                    _show(next, next);
                  }),
                ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              for (final d in weekdays)
                Expanded(child: Text(d, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.muted))),
            ]),
            const SizedBox(height: 8),
            for (var week = 0; week < days.length; week += 7)
              Row(children: [for (final day in days.sublist(week, week + 7)) Expanded(child: _date(c, day))]),
          ]),
        ),
        const SizedBox(height: 18),
        Glass(
          radius: 26,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${full[_selected.weekday - 1]} ${_selected.day} ${months[_selected.month - 1]}',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
                  Text(due.isEmpty ? 'Nothing due. Enjoy the free time!' : '$done of ${due.length} done', style: TextStyle(color: c.muted)),
                ]),
              ),
              RoundButton('plus', label: 'New task on this day', color: lime,
                  onTap: () => widget.shell.edit(draft: {'dueAt': DateTime(_selected.year, _selected.month, _selected.day, 18)})),
            ]),
            if (due.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: LinearProgressIndicator(value: done / due.length, minHeight: 10, borderRadius: BorderRadius.circular(99), backgroundColor: lime, color: blue),
              ),
            for (final t in due)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Glass(
                  radius: 20,
                  color: c.mist,
                  padding: const EdgeInsets.all(14),
                  onTap: () => widget.shell.viewById(t.id),
                  child: Row(children: [
                    Text(MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(t.dueAt)), style: TextStyle(fontSize: 13, color: c.muted)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(t.title, style: TextStyle(fontWeight: FontWeight.w600, decoration: t.completed ? TextDecoration.lineThrough : null)),
                    ),
                    Text(capitalize(t.priority), style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: priorityInk(t.priority, c))),
                  ]),
                ),
              ),
          ]),
        ),
      ],
    );
  }

  Widget _date(Palette c, DateTime day) {
    final picked = sameDay(day, _selected);
    final today = sameDay(day, DateTime.now());
    final count = _on(day).length;
    final color = picked ? Colors.white : (day.month == _month.month ? c.ink : c.muted.withValues(alpha: 0.6));
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _show(DateTime(day.year, day.month), day),
      child: Container(
        height: 60,
        margin: const EdgeInsets.all(1),
        decoration: BoxDecoration(color: picked ? blue : null, borderRadius: BorderRadius.circular(16)),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${day.day}', style: TextStyle(fontSize: 17, fontWeight: today ? FontWeight.w700 : FontWeight.w500, color: color)),
          SizedBox(
            height: 14,
            child: count > 0
                ? Text('$count ${count == 1 ? 'task' : 'tasks'}',
                    maxLines: 1, softWrap: false, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: picked ? Colors.white : c.link))
                : today
                    ? Center(child: CircleAvatar(radius: 3, backgroundColor: picked ? Colors.white : blue))
                    : null,
          ),
        ]),
      ),
    );
  }
}
