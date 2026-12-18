import 'package:flutter/material.dart';

enum SfSelectionSize {
  small(18),
  medium(22);

  const SfSelectionSize(this.diameter);
  final double diameter;
}

@immutable
class SfSelectionColors {
  const SfSelectionColors({this.active, this.inactive, this.mark, this.thumb});
  final Color? active, inactive, mark, thumb;
}

/// 横线、加号与对勾共用一条可变路径。
class SelectionMark extends CustomPainter {
  const SelectionMark(
    this.color,
    this.progress, {
    this.mixed = 0,
    this.plus = false,
  });
  final Color color;
  final double progress, mixed;
  final bool plus;
  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = side * .106
      ..color = color;
    if (plus && progress < 1) {
      final radius = side * .3 * (1 - progress);
      final center = size.center(Offset.zero);
      for (final axis in [Offset(radius, 0), Offset(0, radius)]) {
        canvas.drawLine(center - axis, center + axis, paint);
      }
    }
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(.23 * side, .5 * side)
      ..lineTo(.43 * side, (.70 - .20 * mixed) * side)
      ..lineTo(.77 * side, (.32 + .18 * mixed) * side);
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * progress), paint);
  }

  @override
  bool shouldRepaint(SelectionMark oldDelegate) =>
      color != oldDelegate.color ||
      progress != oldDelegate.progress ||
      mixed != oldDelegate.mixed ||
      plus != oldDelegate.plus;
}
