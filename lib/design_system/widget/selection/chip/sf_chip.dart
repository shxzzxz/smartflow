import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../token/component.dart';
import '../../../token/motion.dart';
import '../../../util/app_disabled_opacity.dart';
import '../../../util/app_motion_builder.dart';
import '../../action/press_feedback/sf_press_feedback.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../selection_style.dart';

enum SfChipPreset { tonal, filled, outlined }

enum SfChipSize {
  small(32, 12, 6, 6),
  medium(36, 14, 8, 14),
  large(42, 16, 8, 18);

  const SfChipSize(this.height, this.fontSize, this.spacing, this.horizontal);
  final double height, fontSize, spacing, horizontal;
  double minHeight(BuildContext context, {int rows = 1}) {
    assert(rows > 0);
    final rowHeight = math.max(
      height,
      MediaQuery.textScalerOf(context).scale(fontSize) * 1.2 + 12,
    );
    return rows * rowHeight + (rows - 1) * spacing;
  }
}

@immutable
class SfChipColors {
  const SfChipColors({this.background, this.foreground, this.border});
  final WidgetStateProperty<Color?>? background, foreground, border;
}

@immutable
class SfChipStyle {
  const SfChipStyle({
    this.preset = SfChipPreset.tonal,
    this.size = SfChipSize.medium,
    this.shape,
    this.cornerRadius,
    this.material = SfSurfaceFinish.auto,
    this.colors = const SfChipColors(),
    this.padding,
    this.labelStyle,
    this.iconSize,
    this.minWidth = 0,
    this.maxWidth = double.infinity,
  }) : assert(shape == null || cornerRadius == null),
       assert(minWidth >= 0 && maxWidth >= minWidth);
  final SfChipPreset preset;
  final SfChipSize size;
  final OutlinedBorder? shape;
  final double? cornerRadius, iconSize;
  final SfSurfaceFinish material;
  final SfChipColors colors;
  final EdgeInsetsGeometry? padding;
  final TextStyle? labelStyle;
  final double minWidth, maxWidth;
}

class SfChip extends StatelessWidget {
  const SfChip({
    super.key,
    required this.label,
    required bool this.selected,
    required this.onSelected,
    this.leading,
    this.trailing,
    this.onRemoved,
    this.enabled = true,
    this.showCheckmark = false,
    this.style = const SfChipStyle(),
    this.pressScaleEnabled = true,
    this.hapticFeedback = true,
    this.tooltip,
    this.semanticLabel,
  }) : onPressed = null;
  const SfChip.action({
    super.key,
    required this.label,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.onRemoved,
    this.enabled = true,
    this.style = const SfChipStyle(),
    this.pressScaleEnabled = true,
    this.hapticFeedback = true,
    this.tooltip,
    this.semanticLabel,
  }) : selected = null,
       onSelected = null,
       showCheckmark = false;
  final String label;
  final String? tooltip, semanticLabel;
  final Widget? leading, trailing;
  final bool? selected;
  final ValueChanged<bool>? onSelected;
  final VoidCallback? onPressed, onRemoved;
  final bool enabled, showCheckmark, pressScaleEnabled, hapticFeedback;
  final SfChipStyle style;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && (onSelected != null || onPressed != null);
    final removable = enabled && onRemoved != null;
    final disabled = !interactive && !removable;
    void activate() {
      if (hapticFeedback) HapticFeedback.selectionClick();
      if (selected != null) {
        onSelected!(!selected!);
      } else {
        onPressed!();
      }
    }

    final scheme = Theme.of(context).colorScheme;
    final neutral = Color.alphaBlend(
      scheme.onSurface.withValues(alpha: .065),
      scheme.surface,
    );
    final filled = style.preset == SfChipPreset.filled;
    final outlined = style.preset == SfChipPreset.outlined;
    final finish = style.material.resolve(
      context,
      automatic: outlined ? SfSurfaceFinish.flat : SfSurfaceFinish.soft,
    );
    final shape =
        style.shape ??
        (style.cornerRadius == null
            ? const StadiumBorder()
            : RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(style.cornerRadius!),
              ));
    final size = style.size;
    final iconSize = style.iconSize ?? size.fontSize + 3;
    final padding =
        style.padding ??
        EdgeInsets.symmetric(horizontal: size.horizontal, vertical: 6);
    final contrast = MediaQuery.highContrastOf(context);
    Color resolve(
      WidgetStateProperty<Color?>? property,
      Color base,
      Color active,
      double progress,
    ) {
      final states = {if (disabled) WidgetState.disabled};
      final start = property?.resolve(states) ?? base;
      final end =
          property?.resolve({...states, WidgetState.selected}) ?? active;
      return Color.lerp(start, end, progress)!;
    }

    final chip = SfPressSurface(
      scaleEnabled: pressScaleEnabled,
      followPointer: false,
      enabled: !disabled,
      child: AppMotionBuilder<double>(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.durationStandard,
        tween: Tween(
          end: selected == true || (selected == null && filled) ? 1.0 : 0.0,
        ),
        builder: (context, progress, _) {
          final background = resolve(
            style.colors.background,
            outlined ? Colors.transparent : neutral,
            filled
                ? scheme.primary
                : scheme.primary.withValues(
                    alpha: AppComponentTokens.selectedContainerOpacity,
                  ),
            progress,
          );
          final accent = Color.alphaBlend(
            scheme.onSurface.withValues(alpha: .18),
            scheme.primary,
          );
          final foreground = resolve(
            style.colors.foreground,
            scheme.onSurfaceVariant,
            filled ? scheme.onPrimary : accent,
            progress,
          );
          final border = resolve(
            style.colors.border,
            contrast || outlined ? scheme.outline : Colors.transparent,
            scheme.primary.withValues(alpha: contrast || outlined ? 1 : .4),
            progress,
          );
          final body = Semantics(
            container: true,
            button: true,
            selected: selected,
            label: semanticLabel ?? label,
            enabled: interactive,
            excludeSemantics: true,
            onTap: interactive ? activate : null,
            child: InkWell(
              onTap: interactive ? activate : null,
              enableFeedback: false,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: size.minHeight(context)),
                child: Padding(
                  padding: padding,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: 4,
                    children: [
                      ?leading,
                      if (showCheckmark)
                        CustomPaint(
                          size: Size.square(iconSize),
                          painter: SelectionMark(
                            foreground,
                            progress,
                            plus: true,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge!
                              .copyWith(
                                fontSize: size.fontSize,
                                height: 1.2,
                                fontWeight: FontWeight.w500,
                              )
                              .merge(style.labelStyle)
                              .copyWith(color: foreground),
                        ),
                      ),
                      ?trailing,
                    ],
                  ),
                ),
              ),
            ),
          );
          final content = IconTheme(
            data: IconThemeData(color: foreground, size: iconSize),
            child: onRemoved == null
                ? body
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: body),
                      Tooltip(
                        message:
                            '${MaterialLocalizations.of(context).deleteButtonTooltip} ${semanticLabel ?? label}',
                        child: InkWell(
                          enableFeedback: false,
                          onTap: !removable
                              ? null
                              : () {
                                  if (hapticFeedback) {
                                    HapticFeedback.selectionClick();
                                  }
                                  onRemoved!();
                                },
                          child: SizedBox.square(
                            dimension: size.height,
                            child: const Icon(Icons.close_rounded),
                          ),
                        ),
                      ),
                    ],
                  ),
          );
          final surface = Material(
            animationDuration: Duration.zero,
            color:
                finish == SfSurfaceFinish.soft || finish == SfSurfaceFinish.flat
                ? background
                : Colors.transparent,
            shape: shape.copyWith(
              side: BorderSide(color: border, width: contrast ? 2 : 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: finish == SfSurfaceFinish.flat
                ? content
                : SfSurfaceLayer(
                    material: finish,
                    backdrop: true,
                    shape: shape,
                    color: finish == SfSurfaceFinish.soft
                        ? Colors.transparent
                        : background,
                    child: content,
                  ),
          );
          return ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: style.minWidth,
              maxWidth: style.maxWidth,
            ),
            child: surface,
          );
        },
      ),
    );
    final result = disabled ? AppDisabledOpacity.wrap(context, chip) : chip;
    return tooltip == null ? result : Tooltip(message: tooltip!, child: result);
  }
}
