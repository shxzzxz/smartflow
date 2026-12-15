import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/elevation.dart';
import 'package:smartflow/design_system/token/radius.dart';

enum AppSurfaceVariant { filled, outlined }

/// 通用表面；变体决定描边，局部圆角保留真实布局场景的覆盖。
class AppSurface extends StatelessWidget {
  const AppSurface({
    required this.child,
    super.key,
    this.variant = AppSurfaceVariant.filled,
    this.borderRadius = AppRadius.radiusXl,
  });
  final Widget child;
  final AppSurfaceVariant variant;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(borderRadius);
    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: radius,
        border: variant == AppSurfaceVariant.outlined
            ? Border.all(
                color: colors.outlineVariant.withValues(
                  alpha: AppComponentTokens.mutedOutlineOpacity,
                ),
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(
              alpha: AppElevation.surfaceShadowOpacity,
            ),
            blurRadius: AppElevation.surfaceShadowBlur,
            offset: AppElevation.surfaceShadowOffset,
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}
