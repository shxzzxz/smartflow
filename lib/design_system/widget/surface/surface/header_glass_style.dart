part of 'sf_surface.dart';

/// 页头保留背景与悬浮控件各自的用户设置，通用表面负责裁切、光影和模糊。
class SfHeaderGlassStyle extends SfSurfaceStyle {
  const SfHeaderGlassStyle.background(this.parameters)
    : floating = false,
      super(material: SfSurfaceFinish.glass);
  const SfHeaderGlassStyle.floating(this.parameters, {required super.radius})
    : floating = true,
      super(material: SfSurfaceFinish.glass);

  final bool floating;
  final AppGlassStyle parameters;

  @override
  _SurfacePaint _resolve(BuildContext context, bool pressed, bool sinking) {
    if (MediaQuery.highContrastOf(context)) {
      return super._resolve(context, pressed, sinking);
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final defaults = floating
        ? AppChromeTheme.defaults.headerControlGlass
        : AppChromeTheme.defaults.headerBackgroundGlass;
    final opacityScale =
        parameters.backgroundOpacity / defaults.backgroundOpacity;
    double opacity(double value) =>
        (value * opacityScale).clamp(0, 1).toDouble();

    final tint = dark
        ? colors.surfaceContainerHighest
        : floating
        ? colors.surfaceContainerLowest
        : colors.surfaceContainerLow;
    final border = (dark ? colors.onSurface : colors.surfaceContainerLowest)
        .withValues(
          alpha: dark
              ? AppComponentTokens.frostedSurfaceDarkBorderOpacity
              : AppComponentTokens.frostedSurfaceBorderOpacity,
        );

    final topOpacity = floating
        ? dark
              ? AppComponentTokens.frostedSurfaceDarkTopOpacity
              : AppComponentTokens.frostedSurfaceTopOpacity
        : dark
        ? AppComponentTokens.frostedBackgroundDarkTopOpacity
        : AppComponentTokens.frostedBackgroundTopOpacity;
    final bottomOpacity = floating
        ? dark
              ? AppComponentTokens.frostedSurfaceDarkBottomOpacity
              : AppComponentTokens.frostedSurfaceBottomOpacity
        : dark
        ? AppComponentTokens.frostedBackgroundDarkBottomOpacity
        : AppComponentTokens.frostedBackgroundBottomOpacity;
    return (
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: !floating || parameters.shadowOpacity == 0
            ? null
            : [
                BoxShadow(
                  color: colors.shadow.withValues(
                    alpha: parameters.shadowOpacity,
                  ),
                  blurRadius: AppElevation.frostedShadowBlur,
                  offset: AppElevation.frostedShadowOffset,
                  blurStyle: BlurStyle.outer,
                ),
              ],
        border: floating
            ? Border.all(color: border, width: AppComponentTokens.outlineWidth)
            : Border(
                bottom: BorderSide(
                  color: colors.outlineVariant.withValues(
                    alpha: AppComponentTokens.frostedBackgroundEdgeOpacity,
                  ),
                  width: AppComponentTokens.outlineWidth,
                ),
              ),
        gradient: LinearGradient(
          begin: floating ? Alignment.topLeft : Alignment.topCenter,
          end: floating ? Alignment.bottomRight : Alignment.bottomCenter,
          colors: [
            tint.withValues(alpha: opacity(topOpacity)),
            if (floating)
              tint.withValues(
                alpha: opacity(
                  dark
                      ? AppComponentTokens.frostedSurfaceDarkMiddleOpacity
                      : AppComponentTokens.frostedSurfaceMiddleOpacity,
                ),
              ),
            tint.withValues(alpha: opacity(bottomOpacity)),
          ],
        ),
      ),
      tint: Colors.transparent,
      illumination: 0.0,
      blur: parameters.blurSigma,
      saturation: parameters.saturation,
    );
  }
}
