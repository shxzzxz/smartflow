import 'package:flutter/material.dart';
import 'package:smartflow/application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/theme/app_appearance_theme.dart';
import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/token/appearance.dart';
import 'package:smartflow/design_system/design_system.dart';

/// 将用户覆盖值解析为完整视觉参数，默认值只在 token 层定义。
abstract final class AppAppearanceValues {
  static AppAppearanceSettings resolve(AppAppearanceSettings settings) {
    return settings.copyWith(
      primaryColor:
          settings.primaryColor == AppAppearanceSettings.useDefaultColor
          ? AppAppearanceTokens.primaryColor
          : settings.primaryColor,
      backgroundSeedColor:
          settings.backgroundSeedColor == AppAppearanceSettings.useDefaultColor
          ? AppAppearanceTokens.backgroundSeedColor
          : settings.backgroundSeedColor,
      gradientDepth:
          settings.gradientDepth == AppAppearanceSettings.useDefaultGradient
          ? AppAppearanceTokens.gradientDepth
          : settings.gradientDepth,
      gradientRange:
          settings.gradientRange == AppAppearanceSettings.useDefaultGradient
          ? AppAppearanceTokens.gradientRange
          : settings.gradientRange
                .clamp(AppAppearanceTokens.minGradientRange, 1)
                .toDouble(),
      navigationGlass: _resolveGlass(
        settings.navigationGlass,
        AppChromeTheme.defaults.navigationGlass,
      ),
      headerBackgroundGlass: _resolveGlass(
        settings.headerBackgroundGlass,
        AppChromeTheme.defaults.headerBackgroundGlass,
      ),
      headerControlGlass: _resolveGlass(
        settings.headerControlGlass,
        AppChromeTheme.defaults.headerControlGlass,
      ),
    );
  }

  static AppGlassSettings _resolveGlass(
    AppGlassSettings settings,
    AppGlassStyle defaults,
  ) {
    double value(double override, double fallback, double maximum) =>
        override == AppGlassSettings.useDefault || !override.isFinite
        ? fallback
        : override.clamp(0, maximum).toDouble();
    return AppGlassSettings(
      blurSigma: value(
        settings.blurSigma,
        defaults.blurSigma,
        AppAppearanceTokens.maxGlassBlur,
      ),
      backgroundOpacity: value(
        settings.backgroundOpacity,
        defaults.backgroundOpacity,
        1,
      ),
      saturation: value(
        settings.saturation,
        defaults.saturation,
        AppAppearanceTokens.maxGlassSaturation,
      ),
      shadowOpacity: value(
        settings.shadowOpacity,
        defaults.shadowOpacity,
        AppAppearanceTokens.maxGlassShadowOpacity,
      ),
    );
  }

  static SfBottomNavigationVariant navigationVariant(
    BottomNavigationStyle style,
  ) => switch (style) {
    BottomNavigationStyle.classic => SfBottomNavigationVariant.fixed,
    BottomNavigationStyle.frostedGlass => SfBottomNavigationVariant.floating,
  };

  static SfSurfaceFinish navigationMaterial(BottomNavigationStyle style) =>
      switch (style) {
        BottomNavigationStyle.classic => SfSurfaceFinish.flat,
        BottomNavigationStyle.frostedGlass => SfSurfaceFinish.glass,
      };

  static AppAppearanceTheme background(AppAppearanceSettings resolved) =>
      AppAppearanceTheme(
        gradientColor: Color(resolved.backgroundSeedColor),
        gradientDepth: resolved.gradientDepth,
        gradientRange: resolved.gradientRange,
        backgroundStyle: switch (resolved.backgroundStyle) {
          AppBackgroundStyle.solid => SfPageBackgroundStyle.solid,
          AppBackgroundStyle.singleGlow => SfPageBackgroundStyle.singleGlow,
          AppBackgroundStyle.multiGlow => SfPageBackgroundStyle.multiGlow,
        },
      );

  static AppChromeTheme chrome(AppAppearanceSettings resolved) {
    AppGlassStyle glass(AppGlassSettings settings) => (
      blurSigma: settings.blurSigma,
      backgroundOpacity: settings.backgroundOpacity,
      saturation: settings.saturation,
      shadowOpacity: settings.shadowOpacity,
    );

    return AppChromeTheme(
      headerStyle: switch (resolved.headerStyle) {
        AppHeaderStyle.classic => AppChromeStyle.classic,
        AppHeaderStyle.frostedGlass => AppChromeStyle.frostedGlass,
      },
      navigationGlass: glass(resolved.navigationGlass),
      headerBackgroundGlass: glass(resolved.headerBackgroundGlass),
      headerControlGlass: glass(resolved.headerControlGlass),
    );
  }
}
