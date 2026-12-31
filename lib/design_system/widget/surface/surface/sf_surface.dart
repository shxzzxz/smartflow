import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../theme/app_chrome_theme.dart';
import '../../../token/component.dart';
import '../../../token/display.dart';
import '../../../token/elevation.dart';
import '../../../token/motion.dart';
import '../../../util/app_motion_builder.dart';
import '../../action/press_feedback/sf_press_feedback.dart';
import '../surface_material/sf_surface_material.dart';

part 'header_glass_style.dart';

enum SfPressFeedback { none, tint, scale, sink, tilt }

enum SfSurfaceShadow {
  none,
  low,
  medium,
  high;

  BoxShadow? _resolve(Color color) {
    if (this == none) return null;
    final (opacity, blur, offset) = switch (this) {
      high => (
        AppElevation.highShadowOpacity,
        AppElevation.highShadowBlur,
        AppElevation.highShadowOffset,
      ),
      medium => (
        AppElevation.mediumShadowOpacity,
        AppElevation.mediumShadowBlur,
        AppElevation.mediumShadowOffset,
      ),
      _ => (
        AppElevation.surfaceShadowOpacity,
        AppElevation.surfaceShadowBlur,
        AppElevation.surfaceShadowOffset,
      ),
    };
    return BoxShadow(
      color: color.withValues(alpha: opacity),
      blurRadius: blur,
      offset: offset,
      blurStyle: BlurStyle.outer,
    );
  }
}

@immutable
class SfSurfaceStyle {
  const SfSurfaceStyle({
    this.material = SfSurfaceFinish.auto,
    this.materialBackdrop = true,
    this.backgroundColor,
    this.foregroundColor,
    this.gradient,
    this.radius = 0,
    this.borderColor,
    this.borderWidth = AppComponentTokens.outlineWidth,
    this.shadow = SfSurfaceShadow.none,
  }) : assert(radius >= 0),
       assert(borderWidth >= 0);

  final SfSurfaceFinish material;
  final bool materialBackdrop;
  final Color? backgroundColor, foregroundColor, borderColor;
  final Gradient? gradient;
  final double radius, borderWidth;
  final SfSurfaceShadow shadow;

  _SurfacePaint _resolve(BuildContext context, bool pressed, bool sinking) {
    final colors = Theme.of(context).colorScheme;
    final contrast = MediaQuery.highContrastOf(context);
    final finish = material.resolve(context, automatic: SfSurfaceFinish.flat);
    final fill = backgroundColor ?? colors.surfaceContainerLowest;
    final outline = contrast ? colors.outline : borderColor;
    final shade = contrast ? null : shadow._resolve(colors.shadow);
    return (
      decoration: BoxDecoration(
        color: fill.withValues(alpha: contrast ? 1 : fill.a * finish.opacity),
        gradient: contrast ? null : gradient,
        borderRadius: BorderRadius.circular(radius),
        border: outline != null && borderWidth > 0
            ? Border.all(color: outline, width: borderWidth)
            : null,
        boxShadow: shade == null ? null : [sinking ? shade.scale(.45) : shade],
      ),
      tint: (foregroundColor ?? colors.onSurface).withValues(
        alpha: pressed ? AppComponentTokens.controlOverlayOpacity : 0,
      ),
      illumination: finish.illumination,
      blur: materialBackdrop ? finish.blurSigma : 0.0,
      saturation: AppComponentTokens.frostedSurfaceSaturation,
    );
  }
}

/// 无内边距的材质表面。提供整块操作时才接入手势和按钮语义。
class SfSurface extends StatefulWidget {
  const SfSurface({
    super.key,
    required this.child,
    this.style = const SfSurfaceStyle(),
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.pressFeedback = SfPressFeedback.tint,
  });

  final Widget child;
  final SfSurfaceStyle style;
  final VoidCallback? onTap, onLongPress;
  final bool enabled;
  final SfPressFeedback pressFeedback;

  @override
  State<SfSurface> createState() => _SfSurfaceState();
}

class _SfSurfaceState extends State<SfSurface> {
  bool _pressed = false;
  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  @override
  void didUpdateWidget(SfSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || !_interactive) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.disableAnimationsOf(context);
    final feedback = widget.pressFeedback;
    final pressed =
        widget.enabled && _pressed && feedback != SfPressFeedback.none;
    final sinking = pressed && !reduce && feedback == SfPressFeedback.sink;
    final paint = widget.style._resolve(context, pressed, sinking);
    final color = widget.style.foregroundColor;
    Widget content = widget.child;
    if (color != null) {
      content = DefaultTextStyle.merge(
        style: TextStyle(color: color),
        child: IconTheme.merge(
          data: IconThemeData(color: color),
          child: content,
        ),
      );
    }
    if (_interactive) {
      content = Semantics(
        container: true,
        button: true,
        enabled: widget.enabled,
        child: InkWell(
          onTap: widget.enabled ? widget.onTap : null,
          onLongPress: widget.enabled ? widget.onLongPress : null,
          onHighlightChanged: (value) {
            if (mounted && value != _pressed) setState(() => _pressed = value);
          },
          highlightColor: Colors.transparent,
          splashFactory: NoSplash.splashFactory,
          child: content,
        ),
      );
      if (feedback == SfPressFeedback.sink ||
          feedback == SfPressFeedback.tilt) {
        content = SfPressLight(child: content);
      }
    }
    content = ExcludeFocus(
      excluding: !widget.enabled,
      child: AbsorbPointer(absorbing: !widget.enabled, child: content),
    );
    final surface = AppMotionBuilder<_SurfacePaint>(
      tween: _SurfaceTween(end: paint),
      duration: reduce || MediaQuery.highContrastOf(context)
          ? Duration.zero
          : pressed
          ? AppMotion.durationFast
          : AppMotion.durationStandard,
      curve: AppMotion.listPress,
      builder: _buildSurface,
      child: Material(type: MaterialType.transparency, child: content),
    );
    final scale = switch (feedback) {
      SfPressFeedback.scale => AppDisplayTokens.pressedSurfaceScale,
      SfPressFeedback.sink => AppDisplayTokens.sunkSurfaceScale,
      SfPressFeedback.tilt => AppDisplayTokens.tiltedSurfaceScale,
      _ => 1.0,
    };
    if (!_interactive || scale == 1) return surface;
    return SfPressSurface(
      enabled: widget.enabled,
      scaleEnabled: true,
      pressDepth: 1 - scale,
      tilt: feedback == SfPressFeedback.tilt,
      followPointer: false,
      child: surface,
    );
  }

  // 材质与内容分层。切换模糊、光照时保留子树的焦点、手势和局部状态。
  Widget _buildSurface(
    BuildContext context,
    _SurfacePaint paint,
    Widget? child,
  ) {
    final box = paint.decoration;
    final radius = box.borderRadius! as BorderRadius;
    return DecoratedBox(
      decoration: BoxDecoration(borderRadius: radius, boxShadow: box.boxShadow),
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(borderRadius: radius, border: box.border),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              Positioned.fill(
                child: buildSurfaceMaterial(
                  context,
                  shape: RoundedRectangleBorder(borderRadius: radius),
                  blurSigma: paint.blur,
                  saturation: paint.saturation,
                  illumination: paint.illumination,
                  color: box.color!,
                  gradient: box.gradient,
                  child: ColoredBox(color: paint.tint),
                ),
              ),
              child!,
            ],
          ),
        ),
      ),
    );
  }
}

typedef _SurfacePaint = ({
  BoxDecoration decoration,
  Color tint,
  double illumination,
  double blur,
  double saturation,
});

class _SurfaceTween extends Tween<_SurfacePaint> {
  _SurfaceTween({required super.end});

  @override
  _SurfacePaint lerp(double t) {
    final a = begin!, b = end!;
    return (
      decoration: BoxDecoration.lerp(a.decoration, b.decoration, t)!,
      tint: Color.lerp(a.tint, b.tint, t)!,
      illumination: ui.lerpDouble(a.illumination, b.illumination, t)!,
      blur: ui.lerpDouble(a.blur, b.blur, t)!,
      saturation: ui.lerpDouble(a.saturation, b.saturation, t)!,
    );
  }
}
