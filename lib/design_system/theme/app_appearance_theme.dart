import 'package:flutter/material.dart';

import '../token/appearance.dart';

enum AppPageBackgroundStyle { solid, singleGlow, multiGlow }

@immutable
class AppAppearanceTheme extends ThemeExtension<AppAppearanceTheme> {
  const AppAppearanceTheme({
    this.gradientColor = const Color(AppAppearanceTokens.backgroundSeedColor),
    this.gradientDepth = AppAppearanceTokens.gradientDepth,
    this.gradientRange = AppAppearanceTokens.gradientRange,
    this.backgroundStyle = AppPageBackgroundStyle.multiGlow,
  });

  final Color gradientColor;
  final double gradientDepth;
  final double gradientRange;
  final AppPageBackgroundStyle backgroundStyle;

  /// 辅助光晕只随背景基色派生，不消费主题色或财务语义色。
  Color get secondaryGradientColor =>
      _shiftGradientHue(AppAppearanceTokens.secondaryGradientHueShift);

  Color get tertiaryGradientColor =>
      _shiftGradientHue(AppAppearanceTokens.tertiaryGradientHueShift);

  Color _shiftGradientHue(double degrees) {
    final hsl = HSLColor.fromColor(gradientColor);
    return hsl.withHue((hsl.hue + degrees) % 360).toColor();
  }

  @override
  AppAppearanceTheme copyWith({
    Color? gradientColor,
    double? gradientDepth,
    double? gradientRange,
    AppPageBackgroundStyle? backgroundStyle,
  }) => AppAppearanceTheme(
    gradientColor: gradientColor ?? this.gradientColor,
    gradientDepth: gradientDepth ?? this.gradientDepth,
    gradientRange: gradientRange ?? this.gradientRange,
    backgroundStyle: backgroundStyle ?? this.backgroundStyle,
  );

  @override
  AppAppearanceTheme lerp(covariant AppAppearanceTheme? other, double t) {
    if (other == null) return this;
    return AppAppearanceTheme(
      gradientColor: Color.lerp(gradientColor, other.gradientColor, t)!,
      gradientDepth: gradientDepth + (other.gradientDepth - gradientDepth) * t,
      gradientRange: gradientRange + (other.gradientRange - gradientRange) * t,
      backgroundStyle: t < 0.5 ? backgroundStyle : other.backgroundStyle,
    );
  }
}
