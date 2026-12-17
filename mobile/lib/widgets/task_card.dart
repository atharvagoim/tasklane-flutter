import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// The time on a line, the title, priority, Ask AI and a round tick.
class TaskCard extends StatelessWidget {
  const TaskCard({super.key, required this.task, required this.onOpen, required this.onToggle, this.onAsk});
  final Task task;
  final VoidCallback onOpen;
  final VoidCallback onToggle;
  final VoidCallback? onAsk;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final l = MaterialLocalizations.of(context);
    final time = l.formatTimeOfDay(TimeOfDay.fromDateTime(task.dueAt)).split(RegExp(r'\s'));
    return Glass(
      radius: 26,
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      onTap: onOpen,
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SizedBox(
            width: 48,
            child: Column(children: [
              Text(time.first, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              if (time.length > 1) Text(time[1], style: TextStyle(fontSize: 11, color: c.muted)),
              const SizedBox(height: 6),
              Expanded(
                child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00A3AEBF), grey]),
                  ),
                ),
              ),
              const CircleAvatar(radius: 4.5, backgroundColor: grey),
            ]),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                task.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: task.completed ? c.muted : c.ink,
                  decoration: task.completed ? TextDecoration.lineThrough : null,
                ),
              ),
              // The day is shown too, because the list can span many days.
              Text(
                '${task.overdue ? 'Overdue · ' : ''}${l.formatShortMonthDay(task.dueAt)} · more…',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: task.overdue ? c.danger : c.link),
              ),
              const SizedBox(height: 14),
              Row(children: [
                CircleAvatar(radius: 4, backgroundColor: priorityDot(task.priority)),
                const SizedBox(width: 7),
                Text(capitalize(task.priority), style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: priorityInk(task.priority, c))),
                const Spacer(),
                if (onAsk != null) Pill('Ask AI', icon: 'spark', color: lime, height: 36, onTap: onAsk),
              ]),
            ]),
          ),
          const SizedBox(width: 6),
          Align(
            alignment: Alignment.topCenter,
            child: Semantics(
              button: true,
              checked: task.completed,
              label: '${task.completed ? 'Reopen' : 'Complete'} ${task.title}',
              child: InkWell(
                onTap: onToggle,
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: task.completed ? blue : c.glass,
                      border: Border.all(color: task.completed ? blue : const Color(0xFF8B95A8), width: 2),
                    ),
                    child: task.completed ? const Icon(Icons.check, size: 18, color: Colors.white) : null,
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// The user's picture, or the default silhouette, in an ink ring.
class Avatar extends StatelessWidget {
  const Avatar({super.key, this.photo, this.size = 48});
  final Uint8List? photo;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size + 8,
        height: size + 8,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Palette.of(context).ink, width: 2.5)),
        child: ClipOval(
          child: photo != null
              ? Image.memory(photo!, fit: BoxFit.cover, gaplessPlayback: true)
              : const ColoredBox(
                  color: Color(0xFFCFCFCF),
                  child: CustomPaint(painter: _Person()),
                ),
        ),
      );
}

class _Person extends CustomPainter {
  const _Person();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 1254;
    final white = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(627 * s, 577 * s), 235 * s, white);
    canvas.drawCircle(Offset(627 * s, 1281 * s), 413 * s, white);
  }

  @override
  bool shouldRepaint(_Person oldDelegate) => false;
}
