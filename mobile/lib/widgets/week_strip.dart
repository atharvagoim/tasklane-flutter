import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';

/// One week at a time. Swipe for other weeks; pick a day to filter by it.
class WeekStrip extends StatefulWidget {
  const WeekStrip({super.key, required this.selected, required this.onPick});
  final DateTime? selected;
  final ValueChanged<DateTime?> onPick;

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState extends State<WeekStrip> {
  static const _back = 8;
  final _pages = PageController(initialPage: _back);
  int _week = _back;

  DateTime get _monday {
    final now = DateTime.now();
    return addDays(now, 1 - now.weekday);
  }

  DateTime _start(int page) => addDays(_monday, (page - _back) * 7);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    final middle = addDays(_start(_week), 3);
    final today = DateTime.now();
    return Column(children: [
      Row(children: [
        Expanded(
          child: Text('${months[middle.month - 1]} ${middle.year}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
        ),
        if (_week != _back)
          TextButton(
            onPressed: () => _pages.animateToPage(_back, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic),
            child: const Text('Today'),
          ),
        const Text('By date', style: TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(width: 6),
        Switch(
          value: widget.selected != null,
          activeTrackColor: c.solid,
          activeThumbColor: c.onSolid,
          onChanged: (on) => widget.onPick(on ? DateTime(today.year, today.month, today.day) : null),
        ),
      ]),
      const SizedBox(height: 4),
      SizedBox(
        height: 80,
        child: PageView.builder(
          controller: _pages,
          itemCount: _back + 26,
          onPageChanged: (page) => setState(() => _week = page),
          itemBuilder: (context, page) => Row(children: [
            for (var i = 0; i < 7; i++) Expanded(child: _day(context, addDays(_start(page), i))),
          ]),
        ),
      ),
    ]);
  }

  Widget _day(BuildContext context, DateTime day) {
    final c = Palette.of(context);
    final picked = widget.selected != null && sameDay(day, widget.selected!);
    final today = sameDay(day, DateTime.now());
    return Semantics(
      button: true,
      selected: picked,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => widget.onPick(picked ? null : day),
        child: Column(children: [
          Text(
            weekdays[day.weekday - 1].toUpperCase(),
            style: TextStyle(fontSize: 12, fontWeight: today || picked ? FontWeight.w700 : FontWeight.w500, color: today || picked ? c.ink : c.muted),
          ),
          const SizedBox(height: 8),
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 43,
            height: 43,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: picked ? c.solid : c.glass,
              border: Border.all(color: today && !picked ? c.ink : c.edge, width: today && !picked ? 2 : 1),
            ),
            child: Text('${day.day}', style: TextStyle(fontSize: 17, fontWeight: today ? FontWeight.w700 : FontWeight.w500, color: picked ? c.onSolid : c.ink)),
          ),
        ]),
      ),
    );
  }
}
