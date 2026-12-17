import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// Completed and pending tasks as a ring, drawn from the top.
class Donut extends StatelessWidget {
  const Donut({super.key, required this.done, required this.total, this.size = 140});
  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = Palette.of(context);
    return Semantics(
      label: 'Progress: $done of $total completed',
      child: TweenAnimationBuilder(
        tween: Tween(begin: 0.0, end: total == 0 ? 0.0 : done / total),
        duration: const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, share, _) => SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _Ring(share),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('$done/$total', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600, height: 1.1)),
                Text('done', style: TextStyle(fontSize: 12, color: c.muted, fontWeight: FontWeight.w600)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  _Ring(this.share);
  final double share;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width * 0.17;
    final rect = (Offset.zero & size).deflate(width / 2);
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * pi, false, stroke..color = grey);
    if (share <= 0) return;
    canvas.drawArc(rect, -pi / 2, 2 * pi * share.clamp(0, 0.999), false, stroke..color = lime);

    final angle = -pi / 2 + 2 * pi * share;
    final end = rect.center + Offset(cos(angle), sin(angle)) * (rect.width / 2);
    canvas.drawCircle(end, width / 2, Paint()..color = lime);
    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..color = night;
    canvas.drawPath(
      Path()
        ..moveTo(end.dx - 5, end.dy)
        ..lineTo(end.dx - 1.5, end.dy + 3.5)
        ..lineTo(end.dx + 5, end.dy - 3.5),
      tick,
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.share != share;
}
