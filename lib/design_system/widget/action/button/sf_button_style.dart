import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../token/component.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import '../../surface/surface_material/sf_surface_material.dart';

enum SfButtonSize {
  small(
    AppComponentTokens.buttonSmallWidth,
    AppComponentTokens.buttonSmallHeight,
    AppSpacing.space12,
    AppSpacing.space4,
    AppTypography.fontSizeSmCompact,
    AppSpacing.space16,
  ),
  medium(
    AppComponentTokens.buttonMediumWidth,
    AppSpacing.space40,
    AppSpacing.space16,
    AppSpacing.space6,
    AppTypography.fontSizeMd,
    AppSpacing.space18,
  ),
  large(
    AppComponentTokens.buttonLargeWidth,
    AppComponentTokens.controlMinHeight,
    AppSpacing.space20,
    AppSpacing.space8,
    AppTypography.fontSizeMdLarge,
    AppSpacing.space20,
  );

  const SfButtonSize(
    this.minWidth,
    this.minHeight,
    this.horizontal,
    this.vertical,
    this.fontSize,
    this.iconSize,
  );
  final double minWidth, minHeight, horizontal, vertical, fontSize, iconSize;
  double get spacing => this == small ? AppSpacing.space4 : AppSpacing.space6;

  double widthFor(SfButtonPreset preset) =>
      preset == SfButtonPreset.borderless ? minHeight : minWidth;
  double horizontalFor(SfButtonPreset preset) =>
      preset == SfButtonPreset.borderless
      ? (this == small ? AppSpacing.space6 : AppSpacing.space12)
      : horizontal;
  double heightFor({required bool described}) =>
      described ? AppComponentTokens.buttonDescriptionHeight : minHeight;
}

enum SfActionTone { primary, neutral, danger }

enum SfButtonPreset {
  primary,
  secondary,
  tonal,
  outlined,
  borderless,
  transparent;

  SfSurfaceFinish get finish => switch (this) {
    primary || secondary || tonal => SfSurfaceFinish.soft,
    transparent => SfSurfaceFinish.glass,
    _ => SfSurfaceFinish.flat,
  };
}

@immutable
class SfButtonColors {
  const SfButtonColors({
    this.tone,
    this.background,
    this.foreground,
    this.icon,
    this.border,
    this.overlay,
    this.shadow,
  });
  final SfActionTone? tone;
  final WidgetStateProperty<Color?>? background,
      foreground,
      icon,
      border,
      overlay,
      shadow;

  SfButtonColors merge(SfButtonColors? other) => SfButtonColors(
    tone: other?.tone ?? tone,
    background: other?.background ?? background,
    foreground: other?.foreground ?? foreground,
    icon: other?.icon ?? icon,
    border: other?.border ?? border,
    overlay: other?.overlay ?? overlay,
    shadow: other?.shadow ?? shadow,
  );

  static SfButtonColors? lerp(SfButtonColors? a, SfButtonColors? b, double t) {
    if (a == null || b == null) return t < .5 ? a : b;
    WidgetStateProperty<Color?>? color(
      WidgetStateProperty<Color?>? x,
      WidgetStateProperty<Color?>? y,
    ) => WidgetStateProperty.lerp<Color?>(x, y, t, Color.lerp);
    return SfButtonColors(
      tone: t < .5 ? a.tone : b.tone,
      background: color(a.background, b.background),
      foreground: color(a.foreground, b.foreground),
      icon: color(a.icon, b.icon),
      border: color(a.border, b.border),
      overlay: color(a.overlay, b.overlay),
      shadow: color(a.shadow, b.shadow),
    );
  }
}

abstract final class SfButtonDefaults {
  static const compact = SfButtonStyle.tonal(size: SfButtonSize.small);
  static const inline = SfButtonStyle.borderless(
    size: SfButtonSize.small,
    iconSize: AppSpacing.space20,
    spacing: AppSpacing.space6,
    padding: EdgeInsets.all(AppSpacing.space6),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
  static const danger = SfButtonColors(tone: SfActionTone.danger);
  static const neutral = SfButtonColors(tone: SfActionTone.neutral);
  static SfButtonColors dangerColors() => danger;

  static SfButtonColors colors(
    ColorScheme scheme,
    SfButtonPreset preset,
    SfActionTone tone,
  ) {
    final (accent, onAccent, soft, onSoft) = switch (tone) {
      SfActionTone.primary => (
        scheme.primary,
        scheme.onPrimary,
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      SfActionTone.danger => (
        scheme.error,
        scheme.onError,
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
      SfActionTone.neutral => (
        scheme.onSurface,
        scheme.surface,
        scheme.surfaceContainerHighest,
        scheme.onSurface,
      ),
    };
    final filled = preset == SfButtonPreset.primary;
    final secondary = preset == SfButtonPreset.secondary;
    final transparent = preset == SfButtonPreset.transparent;
    final tonal = preset == SfButtonPreset.tonal;
    final disabled = scheme.onSurface.withValues(
      alpha: AppComponentTokens.disabledContentOpacity,
    );
    return SfButtonColors(
      background: WidgetStateProperty.resolveWith((states) {
        final inactive = states.contains(WidgetState.disabled);
        if (transparent) {
          return Colors.white.withValues(alpha: inactive ? .10 : .23);
        }
        if (inactive && filled) return accent.withValues(alpha: .34);
        if (inactive && (tonal || secondary)) {
          return scheme.onSurface.withValues(
            alpha: AppComponentTokens.disabledContainerOpacity,
          );
        }
        if (secondary) {
          return Color.lerp(
            scheme.surfaceContainerLowest,
            scheme.surfaceContainerHighest,
            .74,
          );
        }
        if (filled) return accent;
        if (tonal) return soft;
        if (states.contains(WidgetState.selected)) {
          return tone == SfActionTone.danger ? soft : scheme.primaryContainer;
        }
        return Colors.transparent;
      }),
      foreground: WidgetStateProperty.resolveWith((states) {
        if (transparent) {
          return Colors.white.withValues(
            alpha: states.contains(WidgetState.disabled) ? .48 : 1,
          );
        }
        if (states.contains(WidgetState.disabled)) {
          if (filled && scheme.brightness == Brightness.dark) {
            return scheme.onSurface.withValues(alpha: .56);
          }
          return filled ? onAccent.withValues(alpha: .86) : disabled;
        }
        if (secondary) {
          return tone == SfActionTone.danger ? accent : scheme.onSurface;
        }
        if (filled) return onAccent;
        if (tonal) {
          return tone == SfActionTone.primary &&
                  scheme.brightness == Brightness.light
              ? Color.lerp(accent, onSoft, .32)
              : onSoft;
        }
        if (states.contains(WidgetState.selected)) {
          return tone == SfActionTone.danger
              ? onSoft
              : scheme.onPrimaryContainer;
        }
        return accent;
      }),
      border: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? disabled
            : accent.withValues(alpha: AppComponentTokens.mutedOutlineOpacity),
      ),
      overlay: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return Colors.transparent;
        final color = transparent
            ? Colors.white
            : filled
            ? onAccent
            : secondary
            ? scheme.onSurface
            : accent;
        return color.withValues(
          alpha: states.contains(WidgetState.focused)
              ? AppComponentTokens.selectedContainerOpacity * 2
              : AppComponentTokens.controlOverlayOpacity,
        );
      }),
      shadow: WidgetStatePropertyAll(scheme.shadow),
    );
  }
}

@immutable
abstract base class _ButtonProperties {
  const _ButtonProperties({
    this.preset,
    this.size,
    this.constraints,
    this.padding,
    this.spacing,
    this.shape,
    this.cornerRadius,
    this.side,
    this.labelStyle,
    this.maxLines,
    this.overflow,
    this.iconSize,
    this.contentDirection,
    this.alignment,
    this.colors,
    this.material,
    this.materialBackdrop,
    this.elevation,
    this.tapTargetSize,
    this.visualDensity,
  });
  final SfButtonPreset? preset;
  final SfButtonSize? size;
  final BoxConstraints? constraints;
  final EdgeInsetsGeometry? padding;
  final double? spacing;
  final OutlinedBorder? shape;
  final double? cornerRadius;
  final BorderSide? side;
  final TextStyle? labelStyle;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? iconSize;
  final Axis? contentDirection;
  final AlignmentGeometry? alignment;
  final SfButtonColors? colors;
  final SfSurfaceFinish? material;

  /// 磨砂和玻璃默认采样背景。关闭后保留填充与表面光影。
  final bool? materialBackdrop;
  final double? elevation;
  final MaterialTapTargetSize? tapTargetSize;
  final VisualDensity? visualDensity;
}

/// 预设只记录身份。主题、局部参数和状态在 build 时解析。
final class SfButtonStyle extends _ButtonProperties {
  const SfButtonStyle({
    super.preset,
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  });
  const SfButtonStyle.primary({
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  }) : super(preset: SfButtonPreset.primary);
  const SfButtonStyle.secondary({
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  }) : super(preset: SfButtonPreset.secondary);
  const SfButtonStyle.tonal({
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  }) : super(preset: SfButtonPreset.tonal);
  const SfButtonStyle.outlined({
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  }) : super(preset: SfButtonPreset.outlined);
  const SfButtonStyle.borderless({
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  }) : super(preset: SfButtonPreset.borderless);
  const SfButtonStyle.transparent({
    super.size,
    super.constraints,
    super.padding,
    super.spacing,
    super.shape,
    super.cornerRadius,
    super.side,
    super.labelStyle,
    super.maxLines,
    super.overflow,
    super.iconSize,
    super.contentDirection,
    super.alignment,
    super.colors,
    super.material,
    super.materialBackdrop,
    super.elevation,
    super.tapTargetSize,
    super.visualDensity,
  }) : super(preset: SfButtonPreset.transparent);

  SfButtonStyle merge(SfButtonStyle? other) {
    if (other == null) return this;
    return SfButtonStyle(
      preset: other.preset ?? preset,
      size: other.size ?? size,
      constraints: other.constraints ?? constraints,
      padding: other.padding ?? padding,
      spacing: other.spacing ?? spacing,
      shape: other.shape ?? (other.cornerRadius == null ? shape : null),
      cornerRadius:
          other.cornerRadius ?? (other.shape == null ? cornerRadius : null),
      side: other.side ?? side,
      labelStyle: other.labelStyle ?? labelStyle,
      maxLines: other.maxLines ?? maxLines,
      overflow: other.overflow ?? overflow,
      iconSize: other.iconSize ?? iconSize,
      contentDirection: other.contentDirection ?? contentDirection,
      alignment: other.alignment ?? alignment,
      colors: colors?.merge(other.colors) ?? other.colors,
      material: other.material ?? material,
      materialBackdrop: other.materialBackdrop ?? materialBackdrop,
      elevation: other.elevation ?? elevation,
      tapTargetSize: other.tapTargetSize ?? tapTargetSize,
      visualDensity: other.visualDensity ?? visualDensity,
    );
  }

  static SfButtonStyle lerp(SfButtonStyle a, SfButtonStyle b, double t) {
    final nearest = t < .5 ? a : b;
    return SfButtonStyle(
      preset: nearest.preset,
      size: nearest.size,
      constraints: BoxConstraints.lerp(a.constraints, b.constraints, t),
      padding: EdgeInsetsGeometry.lerp(a.padding, b.padding, t),
      spacing: lerpDouble(a.spacing, b.spacing, t),
      shape: nearest.shape,
      cornerRadius: lerpDouble(a.cornerRadius, b.cornerRadius, t),
      side: nearest.side,
      labelStyle: TextStyle.lerp(a.labelStyle, b.labelStyle, t),
      maxLines: nearest.maxLines,
      overflow: nearest.overflow,
      iconSize: lerpDouble(a.iconSize, b.iconSize, t),
      contentDirection: nearest.contentDirection,
      alignment: AlignmentGeometry.lerp(a.alignment, b.alignment, t),
      colors: SfButtonColors.lerp(a.colors, b.colors, t),
      material: nearest.material,
      materialBackdrop: nearest.materialBackdrop,
      elevation: lerpDouble(a.elevation, b.elevation, t),
      tapTargetSize: nearest.tapTargetSize,
      visualDensity: nearest.visualDensity,
    );
  }
}

typedef SfIconButtonStyle = SfButtonStyle;
typedef SfFloatingActionButtonStyle = SfButtonStyle;
