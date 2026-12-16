import 'package:flutter/material.dart';

import '../token/component.dart';
import '../token/elevation.dart';

enum AppChromeStyle { classic, frostedGlass }

typedef AppGlassStyle = ({
  double blurSigma,
  double backgroundOpacity,
  double saturation,
  double shadowOpacity,
});

/// 导航栏与页头使用的完整视觉参数。
@immutable
class AppChromeTheme extends ThemeExtension<AppChromeTheme> {
  const AppChromeTheme({
    this.headerStyle = AppChromeStyle.frostedGlass,
    this.navigationGlass = (
      blurSigma: AppComponentTokens.frostedNavigationBarBlurSigma,
      backgroundOpacity:
          AppComponentTokens.frostedNavigationBarBackgroundOpacity,
      saturation: AppComponentTokens.frostedNavigationBarSaturation,
      shadowOpacity: AppComponentTokens.frostedNavigationBarShadowOpacity,
    ),
    this.headerBackgroundGlass = (
      blurSigma: AppComponentTokens.frostedBackgroundBlurSigma,
      backgroundOpacity: AppComponentTokens.frostedBackgroundTopOpacity,
      saturation: AppComponentTokens.frostedBackgroundSaturation,
      shadowOpacity: AppComponentTokens.frostedBackgroundShadowOpacity,
    ),
    this.headerControlGlass = (
      blurSigma: AppComponentTokens.frostedSurfaceBlurSigma,
      backgroundOpacity: AppComponentTokens.frostedSurfaceTopOpacity,
      saturation: AppComponentTokens.frostedSurfaceSaturation,
      shadowOpacity: AppElevation.frostedShadowOpacity,
    ),
  });

  static const defaults = AppChromeTheme();

  static AppChromeTheme of(BuildContext context) =>
      Theme.of(context).extension<AppChromeTheme>() ?? defaults;

  final AppChromeStyle headerStyle;
  final AppGlassStyle navigationGlass;
  final AppGlassStyle headerBackgroundGlass;
  final AppGlassStyle headerControlGlass;

  bool get usesGlassHeader => headerStyle == AppChromeStyle.frostedGlass;

  @override
  AppChromeTheme copyWith({
    AppChromeStyle? headerStyle,
    AppGlassStyle? navigationGlass,
    AppGlassStyle? headerBackgroundGlass,
    AppGlassStyle? headerControlGlass,
  }) => AppChromeTheme(
    headerStyle: headerStyle ?? this.headerStyle,
    navigationGlass: navigationGlass ?? this.navigationGlass,
    headerBackgroundGlass: headerBackgroundGlass ?? this.headerBackgroundGlass,
    headerControlGlass: headerControlGlass ?? this.headerControlGlass,
  );

  @override
  AppChromeTheme lerp(covariant AppChromeTheme? other, double t) {
    if (other == null) return this;
    AppGlassStyle glass(AppGlassStyle a, AppGlassStyle b) => (
      blurSigma: a.blurSigma + (b.blurSigma - a.blurSigma) * t,
      backgroundOpacity:
          a.backgroundOpacity + (b.backgroundOpacity - a.backgroundOpacity) * t,
      saturation: a.saturation + (b.saturation - a.saturation) * t,
      shadowOpacity: a.shadowOpacity + (b.shadowOpacity - a.shadowOpacity) * t,
    );
    return AppChromeTheme(
      headerStyle: t < 0.5 ? headerStyle : other.headerStyle,
      navigationGlass: glass(navigationGlass, other.navigationGlass),
      headerBackgroundGlass: glass(
        headerBackgroundGlass,
        other.headerBackgroundGlass,
      ),
      headerControlGlass: glass(headerControlGlass, other.headerControlGlass),
    );
  }
}
