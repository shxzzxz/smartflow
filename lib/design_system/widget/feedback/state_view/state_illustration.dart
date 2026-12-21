part of 'sf_state_view.dart';

class _Illustration extends StatelessWidget {
  const _Illustration({
    required this.kind,
    required this.accent,
    required this.dimension,
    required this.animated,
  });
  final SfStateKind kind;
  final Color accent;
  final double dimension;
  final bool animated;
  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final motion = animated && !MediaQuery.disableAnimationsOf(context);
    return RepaintBoundary(
      child: TweenAnimationBuilder<double>(
        duration: motion ? const Duration(milliseconds: 360) : Duration.zero,
        tween: Tween<double>(begin: motion ? 0 : 1, end: 1),
        curve: AppMotion.bottomSpring,
        builder: (_, t, _) => CustomPaint(
          size: Size(dimension, dimension * .84),
          painter: _StatePainter(kind, accent, surface, t),
        ),
      ),
    );
  }
}

/// Artboard: 144 × 120. The base stays grounded while the lid, lens or
/// notification mark settles into position.
class _StatePainter extends CustomPainter {
  const _StatePainter(this.kind, this.accent, this.surface, this.t);
  final SfStateKind kind;
  final Color accent, surface;
  final double t;
  Color tint(double amount) => Color.lerp(surface, accent, amount)!;
  Paint facet(Rect bounds, double a, double b) => Paint()
    ..shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [tint(a), tint(b)],
    ).createShader(bounds);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 144, size.height / 120);
    canvas.drawOval(
      const Rect.fromLTWH(19, 89, 106, 17),
      Paint()
        ..color = accent.withValues(alpha: .16)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(const Offset(116, 33), 5, Paint()..color = tint(.2));
    canvas.drawCircle(const Offset(20, 74), 3, Paint()..color = tint(.45));
    final glint = Path()
      ..moveTo(0, -9)
      ..quadraticBezierTo(1, -1, 8, 0)
      ..quadraticBezierTo(1, 1, 0, 9)
      ..quadraticBezierTo(-1, 1, -8, 0)
      ..quadraticBezierTo(-1, -1, 0, -9);
    canvas.drawPath(
      glint.shift(Offset(33, 27 - 5 * t)),
      Paint()..color = tint(.65),
    );
    canvas.drawPath(
      glint.shift(Offset(117, 73 + 4 * t)),
      Paint()..color = tint(.34),
    );
    switch (kind) {
      case SfStateKind.empty:
        _box(canvas);
      case SfStateKind.noResults:
        _lens(canvas);
      default:
        _alert(canvas);
    }
  }

  void _box(Canvas c) {
    void face(List<Offset> points, double start, double end) {
      final path = Path()..addPolygon(points, true);
      c.drawPath(path, facet(path.getBounds(), start, end));
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 1.1
          ..color = surface.withValues(alpha: .55),
      );
    }

    const left = Offset(34, 47),
        right = Offset(109, 47),
        front = Offset(71, 62),
        back = Offset(72, 32),
        base = Offset(71, 102);
    face([left, back, right, front], .8, .39);
    face([front, right, const Offset(108, 87), base], .68, .46);
    face([left, front, base, const Offset(35, 87)], .1, .46);
    face(
      [
        left,
        front,
        Offset(62 - 6 * t, 79 - 6 * t),
        Offset(24 - 6 * t, 64 - 6 * t),
      ],
      .035,
      .28,
    );
    face(
      [
        front,
        right,
        Offset(117 + 6 * t, 64 - 6 * t),
        Offset(79 + 6 * t, 79 - 6 * t),
      ],
      .14,
      .38,
    );
    c.drawLine(
      const Offset(48, 78),
      const Offset(58, 82),
      Paint()
        ..color = tint(.65)
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 3,
    );
    c.drawCircle(Offset(61, 43 - 22 * t), 4, Paint()..color = tint(.46));
    c.drawCircle(Offset(85, 46 - 18 * t), 2.6, Paint()..color = tint(.8));
  }

  void _lens(Canvas c) {
    c.translate(67, 50);
    c.rotate((t - 1) * .38 - .1);
    final handle = RRect.fromLTRBR(22, 22, 68, 35, const Radius.circular(8));
    c.save();
    c.rotate(math.pi / 4);
    c.translate(2, -28);
    c.drawRRect(handle, facet(handle.outerRect, .36, .96));
    c.restore();
    const lens = Rect.fromLTWH(-34, -34, 68, 68);
    c.drawCircle(const Offset(1, 3), 35, Paint()..color = tint(.65));
    c.drawCircle(Offset.zero, 35, facet(lens, .22, .94));
    c.drawCircle(Offset.zero, 27, facet(lens, .02, .24));
    c.drawArc(
      lens.deflate(13),
      math.pi + .18,
      1.1,
      false,
      Paint()
        ..color = surface
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 4,
    );
    for (var i = -1; i <= 1; i++) {
      c.drawCircle(Offset(i * 9, 3), 2.6, Paint()..color = tint(.7));
    }
  }

  void _alert(Canvas c) {
    final triangle = Path()
      ..moveTo(62, 23)
      ..quadraticBezierTo(72, 6, 82, 23)
      ..lineTo(118, 81)
      ..quadraticBezierTo(126, 97, 108, 97)
      ..lineTo(36, 97)
      ..quadraticBezierTo(18, 97, 26, 81)
      ..close();
    c.drawPath(triangle.shift(const Offset(0, 4)), Paint()..color = tint(.85));
    c.drawPath(triangle, facet(triangle.getBounds(), .25, 1));
    c.drawPath(
      triangle,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = surface.withValues(alpha: .6)
        ..strokeWidth = 1.5,
    );
    c.drawLine(
      Offset(72, 62 - 20 * t),
      const Offset(72, 64),
      Paint()
        ..color = surface
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 8,
    );
    c.drawCircle(const Offset(72, 79), 4.5, Paint()..color = surface);
  }

  @override
  bool shouldRepaint(_StatePainter old) =>
      old.kind != kind ||
      old.t != t ||
      old.accent != accent ||
      old.surface != surface;
}
