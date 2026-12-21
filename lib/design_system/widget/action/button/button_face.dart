import '../../feedback/progress_indicator/sf_progress_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as m show ButtonStyle;

import '../../../theme/app_text_styles.dart';
import '../../../theme/sf_button_theme.dart';
import '../../../token/component.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../press_feedback/sf_press_feedback.dart';
import 'sf_button_style.dart';

/// 文字、图标和悬浮按钮共用解析规则，底层控件负责焦点、键盘和可访问性。
class SfButtonFace {
  SfButtonFace(
    this.context,
    this.family,
    SfButtonStyle? local,
    bool? pressScaleEnabled,
    this.loading, {
    this.described = false,
  }) {
    final theme = SfButtonTheme.of(context, family: family);
    style = theme.resolve(
      local,
      isIcon ? SfButtonPreset.borderless : SfButtonPreset.primary,
    );
    scaleEnabled =
        pressScaleEnabled ??
        !(family == SfButtonFamily.button &&
            borderless &&
            size == SfButtonSize.small);
    reduceMotion = MediaQuery.disableAnimationsOf(context);
  }
  final BuildContext context;
  final SfButtonFamily family;
  final bool loading;
  final bool described;
  late final SfButtonStyle style;
  late final bool scaleEnabled;
  late final bool reduceMotion;

  bool get isIcon => family == SfButtonFamily.icon;
  bool get floating => family == SfButtonFamily.floating;
  SfButtonSize get size =>
      style.size ??
      (isIcon || floating ? SfButtonSize.medium : SfButtonSize.large);
  double get spacing => style.spacing ?? size.spacing;
  bool get borderless => style.preset == SfButtonPreset.borderless;
  late final material = (style.material ?? SfSurfaceFinish.auto).resolve(
    context,
    automatic: style.preset!.finish,
  );
  Duration get duration =>
      reduceMotion ? Duration.zero : AppMotion.durationStandard;
  Duration get loadingDuration =>
      reduceMotion ? Duration.zero : AppMotion.durationFast;
  OutlinedBorder get shape =>
      style.shape ??
      (style.cornerRadius != null
          ? RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(style.cornerRadius!),
            )
          : const StadiumBorder());

  late final _defaults = SfButtonDefaults.colors(
    Theme.of(context).colorScheme,
    highContrastTransparent ? SfButtonPreset.primary : style.preset!,
    style.colors?.tone ??
        (isIcon && borderless ? SfActionTone.neutral : SfActionTone.primary),
  );
  bool get highContrastTransparent =>
      style.preset == SfButtonPreset.transparent &&
      MediaQuery.highContrastOf(context);

  Color _resolve(
    WidgetStateProperty<Color?>? override,
    WidgetStateProperty<Color?> fallback,
    Set<WidgetState> states,
  ) {
    final effective = loading
        ? (Set.of(states)..remove(WidgetState.disabled))
        : states;
    return override?.resolve(effective) ?? fallback.resolve(effective)!;
  }

  Widget progress() => SizedBox.square(
    dimension: AppComponentTokens.loadingIndicatorSize,
    child: SfProgressIndicator.circular(
      strokeWidth: AppComponentTokens.loadingIndicatorStrokeWidth,
      color: _resolve(style.colors?.foreground, _defaults.foreground!, {}),
      semanticsLabel: isIcon ? '加载中' : '提交中',
    ),
  );

  m.ButtonStyle materialStyle() {
    final small = size == SfButtonSize.small;
    final minHeight = floating
        ? size.minHeight + AppSpacing.space16
        : size.heightFor(described: described);
    final minWidth = isIcon || floating
        ? minHeight
        : size.widthFor(style.preset!);
    final constraints =
        style.constraints ??
        BoxConstraints(minWidth: minWidth, minHeight: minHeight);
    final layered = material != SfSurfaceFinish.flat;
    // 轻质感只在 Material 的实色填充上绘制光影，模糊材质则需透出真实背景。
    final replaceFill = layered && material != SfSurfaceFinish.soft;
    final colors = style.colors;
    Color background(Set<WidgetState> states) =>
        _resolve(colors?.background, _defaults.background!, states);
    Color foreground(Set<WidgetState> states) =>
        _resolve(colors?.foreground, _defaults.foreground!, states);
    final horizontal = size.horizontalFor(style.preset!);
    return m.ButtonStyle(
      minimumSize: WidgetStatePropertyAll(constraints.smallest),
      maximumSize: WidgetStatePropertyAll(constraints.biggest),
      visualDensity: style.visualDensity ?? VisualDensity.standard,
      tapTargetSize: style.tapTargetSize,
      padding: WidgetStatePropertyAll(
        style.padding ??
            (isIcon
                ? EdgeInsets.zero
                : EdgeInsets.symmetric(
                    horizontal: floating ? AppSpacing.space16 : horizontal,
                    vertical: size.vertical,
                  )),
      ),
      shape: WidgetStatePropertyAll(shape),
      alignment: style.alignment,
      iconSize: WidgetStatePropertyAll(
        style.iconSize ??
            (isIcon || floating
                ? size.iconSize + AppSpacing.space6
                : size.iconSize),
      ),
      textStyle: WidgetStatePropertyAll(
        style.labelStyle ??
            (small && borderless
                ? context.appTextStyles.actionLabel
                : Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: size == SfButtonSize.large
                        ? AppTypography.titleWeight
                        : AppTypography.emphasisWeight,
                    fontSize: size.fontSize,
                    height: AppTypography.lineHeightTitle,
                    letterSpacing: AppTypography.letterSpacingTight,
                  )),
      ),
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) => replaceFill ? Colors.transparent : background(states),
      ),
      foregroundColor: WidgetStateProperty.resolveWith(foreground),
      iconColor: WidgetStateProperty.resolveWith(
        (states) => _resolve(
          colors?.icon,
          WidgetStateProperty.resolveWith(foreground),
          states,
        ),
      ),
      shadowColor: WidgetStateProperty.resolveWith(
        (states) => _resolve(colors?.shadow, _defaults.shadow!, states),
      ),
      side: WidgetStateProperty.resolveWith(
        (states) =>
            style.side ??
            (style.preset == SfButtonPreset.outlined
                ? BorderSide(
                    color: _resolve(colors?.border, _defaults.border!, states),
                  )
                : shape.side),
      ),
      elevation: WidgetStatePropertyAll(style.elevation ?? 0.0),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => _resolve(colors?.overlay, _defaults.overlay!, states),
      ),
      splashFactory: NoSplash.splashFactory,
      animationDuration: duration,
      backgroundBuilder: layered
          ? (context, states, child) {
              final disabled =
                  !loading && states.contains(WidgetState.disabled);
              if (disabled && !replaceFill) return child!;
              return SfSurfaceLayer(
                material: disabled ? SfSurfaceFinish.flat : material,
                backdrop: style.materialBackdrop ?? true,
                shape: shape,
                color: replaceFill ? background(states) : Colors.transparent,
                child: material.lit && !disabled && !reduceMotion
                    ? SfPressLight(child: child!)
                    : child!,
              );
            }
          : null,
    );
  }

  Widget wrap(Widget child, bool enabled, WidgetStatesController? controller) =>
      SfPressSurface(
        scaleEnabled: scaleEnabled,
        followPointer: floating && scaleEnabled,
        enabled: enabled && !loading,
        statesController: controller,
        child: floating && style.elevation == null && enabled
            ? DecoratedBox(
                decoration: ShapeDecoration(
                  shape: shape.copyWith(side: BorderSide.none),
                  shadows: [
                    BoxShadow(
                      color:
                          style.colors?.shadow?.resolve({}) ??
                          Theme.of(
                            context,
                          ).colorScheme.primary.withValues(alpha: .23),
                      blurRadius: AppSpacing.space16,
                      offset: const Offset(0, AppSpacing.space6),
                      blurStyle: material.supportsBlur
                          ? BlurStyle.outer
                          : BlurStyle.normal,
                    ),
                  ],
                ),
                child: child,
              )
            : child,
      );

  Widget build(
    Widget child,
    VoidCallback? onPressed,
    VoidCallback? onLongPress, {
    WidgetStatesController? statesController,
  }) {
    final callback = loading ? null : onPressed;
    final longPress = loading ? null : onLongPress;
    final resolved = materialStyle();
    final button = switch (style.preset!) {
      SfButtonPreset.borderless => TextButton(
        onPressed: callback,
        onLongPress: longPress,
        statesController: statesController,
        style: resolved,
        child: child,
      ),
      SfButtonPreset.outlined => OutlinedButton(
        onPressed: callback,
        onLongPress: longPress,
        statesController: statesController,
        style: resolved,
        child: child,
      ),
      _ => FilledButton(
        onPressed: callback,
        onLongPress: longPress,
        statesController: statesController,
        style: resolved,
        child: child,
      ),
    };
    return wrap(
      button,
      callback != null || longPress != null,
      statesController,
    );
  }
}
