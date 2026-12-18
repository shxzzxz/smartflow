import 'package:flutter/material.dart';

import '../../theme/app_chrome_theme.dart';
import '../../token/component.dart';
import '../../token/elevation.dart';
import '../surface/surface_material/sf_surface_material.dart';

Color overlayScrim(BuildContext context) {
  final colors = Theme.of(context).colorScheme;
  return colors.scrim.withValues(
    alpha: colors.brightness == Brightness.dark
        ? AppComponentTokens.overlayDarkScrimOpacity
        : AppComponentTokens.overlayScrimOpacity,
  );
}

/// 弹层共用材质，模糊范围限于轮廓内部，操作控件在独立的透明 Material 上绘制。
class OverlaySurface extends StatelessWidget {
  const OverlaySurface({
    super.key,
    required this.shape,
    required this.material,
    required this.child,
    this.backgroundColor,
  });

  final OutlinedBorder shape;
  final SfSurfaceFinish material;
  final Color? backgroundColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final finish = material.resolve(
      context,
      automatic: AppChromeTheme.of(context).usesGlassHeader
          ? SfSurfaceFinish.frosted
          : SfSurfaceFinish.soft,
    );
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: [
          BoxShadow(
            color: colors.shadow.withValues(
              alpha: AppElevation.frostedShadowOpacity,
            ),
            blurRadius: AppElevation.frostedShadowBlur,
            offset: AppElevation.surfaceShadowOffset,
          ),
          if (finish.supportsBlur)
            BoxShadow(
              color: colors.shadow.withValues(
                alpha: AppElevation.surfaceShadowOpacity,
              ),
              blurRadius: AppElevation.surfaceShadowBlur,
            ),
        ],
      ),
      child: SfSurfaceLayer(
        material: finish,
        backdrop: true,
        shape: shape,
        color: backgroundColor ?? colors.surfaceContainerLowest,
        child: Material(type: MaterialType.transparency, child: child),
      ),
    );
  }
}
