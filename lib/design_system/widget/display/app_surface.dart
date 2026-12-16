import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/display.dart';
import 'package:smartflow/design_system/token/elevation.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/radius.dart';

enum AppSurfaceVariant { filled, outlined }

enum AppSurfacePressFeedback { tint, scale }

/// 填充表面带柔影，描边表面无阴影；整块只有一个操作时可声明交互。
class AppSurface extends StatefulWidget {
  const AppSurface({
    required this.child,
    super.key,
    this.variant = AppSurfaceVariant.filled,
    this.borderRadius = AppRadius.radiusXl,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.pressFeedback = AppSurfacePressFeedback.tint,
  });

  final Widget child;
  final AppSurfaceVariant variant;
  final double borderRadius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool enabled;
  final AppSurfacePressFeedback pressFeedback;

  @override
  State<AppSurface> createState() => _AppSurfaceState();
}

class _AppSurfaceState extends State<AppSurface> {
  var _pressed = false;

  bool get _interactive => widget.onTap != null || widget.onLongPress != null;

  @override
  void didUpdateWidget(covariant AppSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled || !_interactive) _pressed = false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(widget.borderRadius);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final pressed = _pressed && widget.enabled;
    final decoration = BoxDecoration(
      color: pressed
          ? Color.alphaBlend(
              colors.onSurface.withValues(
                alpha: AppComponentTokens.controlOverlayOpacity,
              ),
              colors.surfaceContainerLowest,
            )
          : colors.surfaceContainerLowest,
      borderRadius: radius,
      border: widget.variant == AppSurfaceVariant.outlined
          ? Border.all(
              color: colors.outlineVariant.withValues(
                alpha: AppComponentTokens.mutedOutlineOpacity,
              ),
              width: AppComponentTokens.outlineWidth,
            )
          : null,
      boxShadow: widget.variant == AppSurfaceVariant.filled
          ? [
              BoxShadow(
                color: colors.shadow.withValues(
                  alpha: AppElevation.surfaceShadowOpacity,
                ),
                blurRadius: AppElevation.surfaceShadowBlur,
                offset: AppElevation.surfaceShadowOffset,
              ),
            ]
          : null,
    );
    final content = Material(
      color: Colors.transparent,
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: _interactive
          ? Semantics(
              container: true,
              button: true,
              enabled: widget.enabled,
              child: InkWell(
                onTap: widget.enabled ? widget.onTap : null,
                onLongPress: widget.enabled ? widget.onLongPress : null,
                onHighlightChanged: (pressed) {
                  if (_pressed != pressed) {
                    setState(() => _pressed = pressed);
                  }
                },
                borderRadius: radius,
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                child: widget.child,
              ),
            )
          : widget.child,
    );
    if (!_interactive) {
      return Container(decoration: decoration, child: content);
    }
    final duration = reduceMotion
        ? Duration.zero
        : pressed
        ? AppMotion.durationFast
        : AppMotion.durationStandard;
    final surface = AnimatedContainer(
      duration: duration,
      curve: AppMotion.curveDecelerate,
      decoration: decoration,
      child: content,
    );
    if (widget.pressFeedback == AppSurfacePressFeedback.tint) return surface;
    return AnimatedScale(
      scale: pressed && !reduceMotion
          ? AppDisplayTokens.pressedSurfaceScale
          : 1,
      duration: duration,
      curve: AppMotion.curveDecelerate,
      child: surface,
    );
  }
}
