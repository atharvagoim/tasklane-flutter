import 'package:flutter/material.dart';

class Task {
  Task({
    required this.id,
    required this.title,
    required this.description,
    required this.priority,
    required this.dueAt,
    required this.completed,
    this.postponeCount = 0,
  });

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        priority: json['priority'] as String? ?? 'medium',
        dueAt: DateTime.parse(json['dueAt'] as String).toLocal(),
        completed: json['completed'] as bool? ?? false,
        postponeCount: json['postponeCount'] as int? ?? 0,
      );

  final String id;
  final String title;
  final String description;
  final String priority;
  final DateTime dueAt;
  final bool completed;
  final int postponeCount;

  bool get overdue => !completed && dueAt.isBefore(DateTime.now());
}

const priorities = ['low', 'medium', 'high'];

String capitalize(String text) => '${text[0].toUpperCase()}${text.substring(1)}';

String formatDue(BuildContext context, DateTime date) {
  final l = MaterialLocalizations.of(context);
  return '${l.formatMediumDate(date)}, ${l.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
}

void showMessage(BuildContext context, Object message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text('$message')));
}

bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

/// Calendar days, not 24-hour steps, so clock changes cannot shift a date.
DateTime addDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const months = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];

String fromNow(DateTime date) {
  final minutes = date.difference(DateTime.now()).inMinutes;
  final a = minutes.abs();
  final (n, unit) = a < 60 ? (a, 'minute') : a < 36 * 60 ? ((a / 60).round(), 'hour') : ((a / 1440).round(), 'day');
  final text = '$n $unit${n == 1 ? '' : 's'}';
  return minutes < 0 ? '$text ago' : 'in $text';
}

/// Offline quick add: reads "DBMS revision friday 6pm high" without any AI.
({String title, String priority, DateTime dueAt}) parseQuickAdd(String text, [DateTime? at]) {
  final now = at ?? DateTime.now();
  var title = ' $text ';
  RegExpMatch? take(String pattern) {
    final regex = RegExp(pattern, caseSensitive: false);
    final match = regex.firstMatch(title);
    if (match != null) title = title.replaceFirst(regex, ' ');
    return match;
  }

  const days = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  final priority = take(r'\s(high|medium|low)(?: priority)?(?=\s)')?.group(1)!.toLowerCase() ?? 'medium';
  var due = DateTime(now.year, now.month, now.day);
  var dated = false;
  final relative = take(r'\s(today|tomorrow)(?=\s)');
  final weekday = relative == null ? take('\\s(?:on |next )?(${days.join('|')})(?=\\s)') : null;
  if (relative != null) {
    if (relative.group(1)!.toLowerCase() == 'tomorrow') due = addDays(due, 1);
    dated = true;
  } else if (weekday != null) {
    final ahead = (days.indexOf(weekday.group(1)!.toLowerCase()) + 1 - due.weekday + 7) % 7;
    due = addDays(due, ahead == 0 ? 7 : ahead);
    dated = true;
  }
  final time = take(r'\s(?:at )?(1[0-2]|0?[1-9])(?::([0-5]\d))?\s?(am|pm)(?=\s)');
  if (time != null) {
    final hour = int.parse(time.group(1)!) % 12 + (time.group(3)!.toLowerCase() == 'pm' ? 12 : 0);
    due = DateTime(due.year, due.month, due.day, hour, int.parse(time.group(2) ?? '0'));
    if (!dated && !due.isAfter(now)) due = DateTime(due.year, due.month, due.day + 1, due.hour, due.minute);
  } else {
    due = DateTime(due.year, due.month, due.day, 23, 59);
  }
  return (title: title.replaceAll(RegExp(r'\s+'), ' ').trim(), priority: priority, dueAt: due);
}
