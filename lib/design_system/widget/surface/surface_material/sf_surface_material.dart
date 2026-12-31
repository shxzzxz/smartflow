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

  double get blurSigma => switch (this) {
    SfSurfaceFinish.glass => AppComponentTokens.frostedSurfaceBlurSigma,
    SfSurfaceFinish.frosted => 16,
    _ => 0,
  };

  double get illumination => this == SfSurfaceFinish.glass
      ? 1
      : lit
      ? 1 / 3
      : 0;

  double get opacity => switch (this) {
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
  Widget build(BuildContext context) => ClipPath(
    clipper: ShapeBorderClipper(shape: shape),
    child: buildSurfaceMaterial(
      context,
      shape: shape,
      color: color.withValues(alpha: color.a * material.opacity),
      illumination: material.illumination,
      blurSigma: backdrop ? material.blurSigma : 0,
      child: child,
    ),
  );
}

/// 调用方按轮廓裁切，材质参数可以来自预设，也可以逐帧插值。
Widget buildSurfaceMaterial(
  BuildContext context, {
  required OutlinedBorder shape,
  required Color color,
  required double illumination,
  required double blurSigma,
  required Widget child,
  double saturation = AppComponentTokens.frostedSurfaceSaturation,
  Gradient? gradient,
}) {
  Widget surface = child;
  if (illumination > 0) {
    surface = CustomPaint(
      painter: _SurfaceLight(shape, illumination, Directionality.of(context)),
      child: surface,
    );
  }
  if (gradient != null) {
    surface = DecoratedBox(
      decoration: BoxDecoration(gradient: gradient),
      child: surface,
    );
  }
  surface = ColoredBox(color: color, child: surface);
  if (blurSigma <= 0 || color.a == 1) return surface;
  final blur = ui.ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma);
  return BackdropFilter(
    filter: saturation == 1
        ? blur
        : ui.ImageFilter.compose(
            outer: ColorFilter.saturation(saturation),
            inner: blur,
          ),
    child: surface,
  );
}

/// 两侧掠光沿实际轮廓绘制，底部逐渐加深，避免整圈白描边。
class _SurfaceLight extends CustomPainter {
  const _SurfaceLight(this.shape, this.intensity, this.direction);
  final OutlinedBorder shape;
  final double intensity;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rect = Offset.zero & size;
    final path = shape.getOuterPath(rect, textDirection: direction);
    final glass = ((intensity * 3 - 1) / 2).clamp(0.0, 1.0);
    final light = .54 * intensity;
    final shade = intensity * (.135 - .005 * glass);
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
          ui.lerpDouble(
            AppComponentTokens.outlineWidth,
            AppComponentTokens.focusedOutlineWidth,
            glass,
          )!
      ..shader = LinearGradient(
        begin: const Alignment(-.35, -1),
        end: const Alignment(.35, 1),
        colors: [
          Colors.white.withValues(alpha: light),
          Colors.white.withValues(alpha: light * .12),
          Colors.black.withValues(alpha: shade),
          Colors.white.withValues(alpha: light * (.18 + .62 * glass)),
        ],
        stops: const [0, .4, .76, 1],
      ).createShader(rect);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SurfaceLight oldDelegate) =>
      oldDelegate.shape != shape ||
      oldDelegate.direction != direction ||
      oldDelegate.intensity != intensity;
}
