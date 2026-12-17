import 'package:flutter/material.dart' as m;
import 'package:flutter/widgets.dart';

import '../widget/action/button/sf_button_style.dart';

enum SfButtonFamily { button, icon, floating, segmented }

@immutable
class SfButtonThemeData {
  const SfButtonThemeData({
    this.style = const SfButtonStyle(),
    this.primaryStyle = const SfButtonStyle(),
    this.secondaryStyle = const SfButtonStyle(),
    this.tonalStyle = const SfButtonStyle(),
    this.outlinedStyle = const SfButtonStyle(),
    this.borderlessStyle = const SfButtonStyle(),
    this.transparentStyle = const SfButtonStyle(),
  });

  final SfButtonStyle style,
      primaryStyle,
      secondaryStyle,
      tonalStyle,
      outlinedStyle,
      borderlessStyle,
      transparentStyle;

  SfButtonStyle _preset(SfButtonPreset preset) => switch (preset) {
    SfButtonPreset.primary => primaryStyle,
    SfButtonPreset.secondary => secondaryStyle,
    SfButtonPreset.tonal => tonalStyle,
    SfButtonPreset.outlined => outlinedStyle,
    SfButtonPreset.borderless => borderlessStyle,
    SfButtonPreset.transparent => transparentStyle,
  };

  SfButtonStyle resolve(SfButtonStyle? local, SfButtonPreset fallback) {
    final preset = local?.preset ?? style.preset ?? fallback;
    return style
        .merge(_preset(preset))
        .merge(local)
        .merge(SfButtonStyle(preset: preset));
  }

  SfButtonThemeData merge(SfButtonThemeData other) {
    // 局部通用样式的优先级高于上层的预设覆盖。
    SfButtonStyle combine(SfButtonPreset preset) =>
        _preset(preset).merge(other.style).merge(other._preset(preset));
    return SfButtonThemeData(
      style: style.merge(other.style),
      primaryStyle: combine(SfButtonPreset.primary),
      secondaryStyle: combine(SfButtonPreset.secondary),
      tonalStyle: combine(SfButtonPreset.tonal),
      outlinedStyle: combine(SfButtonPreset.outlined),
      borderlessStyle: combine(SfButtonPreset.borderless),
      transparentStyle: combine(SfButtonPreset.transparent),
    );
  }

  SfButtonThemeData lerp(
    SfButtonThemeData other,
    double t,
  ) => SfButtonThemeData(
    style: SfButtonStyle.lerp(style, other.style, t),
    primaryStyle: SfButtonStyle.lerp(primaryStyle, other.primaryStyle, t),
    secondaryStyle: SfButtonStyle.lerp(secondaryStyle, other.secondaryStyle, t),
    tonalStyle: SfButtonStyle.lerp(tonalStyle, other.tonalStyle, t),
    outlinedStyle: SfButtonStyle.lerp(outlinedStyle, other.outlinedStyle, t),
    borderlessStyle: SfButtonStyle.lerp(
      borderlessStyle,
      other.borderlessStyle,
      t,
    ),
    transparentStyle: SfButtonStyle.lerp(
      transparentStyle,
      other.transparentStyle,
      t,
    ),
  );
}

typedef SfIconButtonThemeData = SfButtonThemeData;
typedef SfFloatingActionButtonThemeData = SfButtonThemeData;
typedef SfSegmentedButtonThemeData = SfButtonThemeData;

/// 通过 Flutter ThemeData.extensions 注入。各按钮族独立覆盖。
@immutable
class SfButtonThemes extends m.ThemeExtension<SfButtonThemes> {
  const SfButtonThemes({
    this.buttonTheme = const SfButtonThemeData(),
    this.iconButtonTheme = const SfIconButtonThemeData(),
    this.floatingActionButtonTheme = const SfFloatingActionButtonThemeData(),
    this.segmentedButtonTheme = const SfSegmentedButtonThemeData(),
  });

  final SfButtonThemeData buttonTheme,
      iconButtonTheme,
      floatingActionButtonTheme,
      segmentedButtonTheme;

  static SfButtonThemes of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SfButtonTheme>()?.data ??
      m.Theme.of(context).extension<SfButtonThemes>() ??
      const SfButtonThemes();

  SfButtonThemeData family(SfButtonFamily family) => switch (family) {
    SfButtonFamily.button => buttonTheme,
    SfButtonFamily.icon => iconButtonTheme,
    SfButtonFamily.floating => floatingActionButtonTheme,
    SfButtonFamily.segmented => segmentedButtonTheme,
  };

  @override
  SfButtonThemes copyWith({
    SfButtonThemeData? buttonTheme,
    SfButtonThemeData? iconButtonTheme,
    SfButtonThemeData? floatingActionButtonTheme,
    SfButtonThemeData? segmentedButtonTheme,
  }) => SfButtonThemes(
    buttonTheme: buttonTheme ?? this.buttonTheme,
    iconButtonTheme: iconButtonTheme ?? this.iconButtonTheme,
    floatingActionButtonTheme:
        floatingActionButtonTheme ?? this.floatingActionButtonTheme,
    segmentedButtonTheme: segmentedButtonTheme ?? this.segmentedButtonTheme,
  );

  @override
  SfButtonThemes lerp(covariant SfButtonThemes? other, double t) {
    if (other == null) return this;
    return SfButtonThemes(
      buttonTheme: buttonTheme.lerp(other.buttonTheme, t),
      iconButtonTheme: iconButtonTheme.lerp(other.iconButtonTheme, t),
      floatingActionButtonTheme: floatingActionButtonTheme.lerp(
        other.floatingActionButtonTheme,
        t,
      ),
      segmentedButtonTheme: segmentedButtonTheme.lerp(
        other.segmentedButtonTheme,
        t,
      ),
    );
  }
}

class SfButtonTheme extends InheritedTheme {
  const SfButtonTheme({super.key, required this.data, required super.child});
  final SfButtonThemes data;

  static SfButtonThemeData of(
    BuildContext context, {
    SfButtonFamily family = SfButtonFamily.button,
  }) => SfButtonThemes.of(context).family(family);

  static Widget merge({
    required SfButtonThemeData data,
    SfButtonFamily family = SfButtonFamily.button,
    required Widget child,
  }) => Builder(
    builder: (context) {
      final base = SfButtonThemes.of(context);
      final merged = base.family(family).merge(data);
      return SfButtonTheme(
        data: switch (family) {
          SfButtonFamily.button => base.copyWith(buttonTheme: merged),
          SfButtonFamily.icon => base.copyWith(iconButtonTheme: merged),
          SfButtonFamily.floating => base.copyWith(
            floatingActionButtonTheme: merged,
          ),
          SfButtonFamily.segmented => base.copyWith(
            segmentedButtonTheme: merged,
          ),
        },
        child: child,
      );
    },
  );

  @override
  Widget wrap(BuildContext context, Widget child) =>
      SfButtonTheme(data: data, child: child);
  @override
  bool updateShouldNotify(SfButtonTheme oldWidget) => oldWidget.data != data;
}
