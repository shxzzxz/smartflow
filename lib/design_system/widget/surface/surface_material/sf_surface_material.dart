import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../token/component.dart';

enum SfSurfaceFinish {
  auto,
  flat,
  soft,
  translucent,
  frosted,
  glass;

  bool get supportsBlur => this == glass || this == frosted;
}

extension SfSurfaceRendering on SfSurfaceFinish {
  SfSurfaceFinish resolve(
    BuildContext context, {
    required SfSurfaceFinish automatic,
  }) {
    if (MediaQuery.highContrastOf(context)) return SfSurfaceFinish.flat;
    return this == SfSurfaceFinish.auto ? automatic : this;
  }

  bool get lit => supportsBlur || this == SfSurfaceFinish.soft;

  double get _opacity => switch (this) {
    SfSurfaceFinish.glass => .76,
    SfSurfaceFinish.frosted => .86,
    SfSurfaceFinish.translucent => .68,
    _ => 1,
  };
}

/// 模糊只采样轮廓之内的背景。文字和图标位于光影之上，保持清晰。
class SfSurfaceLayer extends StatelessWidget {
  const SfSurfaceLayer({
    super.key,
    required this.material,
    required this.backdrop,
    required this.shape,
    required this.color,
    required this.child,
  });

  final SfSurfaceFinish material;
  final bool backdrop;
  final OutlinedBorder shape;
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = color.withValues(alpha: color.a * material._opacity);
    Widget surface = ColoredBox(
      color: base,
      child: material.lit
          ? CustomPaint(
              painter: _SurfaceLight(
                shape,
                material,
                Directionality.of(context),
              ),
              child: child,
            )
          : child,
    );
    if (backdrop && material.supportsBlur && base.a < 1) {
      final sigma = material == SfSurfaceFinish.glass ? 8.0 : 16.0;
      surface = BackdropFilter(
        filter: ui.ImageFilter.compose(
          outer: ColorFilter.saturation(
            AppComponentTokens.frostedSurfaceSaturation,
          ),
          inner: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        ),
        child: surface,
      );
    }
    return ClipPath(
      clipper: ShapeBorderClipper(shape: shape),
      child: surface,
    );
  }
}

/// 两侧掠光沿实际轮廓绘制，底部逐渐加深，避免整圈白描边。
class _SurfaceLight extends CustomPainter {
  const _SurfaceLight(this.shape, this.finish, this.direction);
  final OutlinedBorder shape;
  final SfSurfaceFinish finish;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect, textDirection: direction);
    final glass = finish == SfSurfaceFinish.glass;
    final light = glass ? .54 : .18;
    final shade = glass ? .13 : .045;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: light * .48),
          Colors.white.withValues(alpha: 0),
          Colors.transparent,
          Colors.black.withValues(alpha: shade),
        ],
        stops: const [0, .55, .72, 1],
      ).createShader(rect);
    canvas.drawPath(path, paint);
    // 轮廓外半边由裁切去掉，保证不同圆角的内描边等宽。
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth =
          2 *
          (glass
              ? AppComponentTokens.focusedOutlineWidth
              : AppComponentTokens.outlineWidth)
      ..shader = LinearGradient(
        begin: const Alignment(-.35, -1),
        end: const Alignment(.35, 1),
        colors: [
          Colors.white.withValues(alpha: light),
          Colors.white.withValues(alpha: light * .12),
          Colors.black.withValues(alpha: shade),
          Colors.white.withValues(alpha: light * (glass ? .8 : .18)),
        ],
        stops: const [0, .4, .76, 1],
      ).createShader(rect);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SurfaceLight oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.direction != direction ||
      oldDelegate.finish != finish;
}
