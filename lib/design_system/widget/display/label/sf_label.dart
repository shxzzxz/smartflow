import 'package:flutter/material.dart';
import '../../../theme/app_text_styles.dart';
import '../../../token/motion.dart';
import '../../../token/radius.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import '../../../util/app_motion_builder.dart';
import '../../feedback/feedback_transition.dart';
import '../../feedback/sf_status_tone.dart';
import '../../surface/surface_material/sf_surface_material.dart';

enum SfLabelVariant { tonal, filled, outlined, plain }

enum SfLabelShape { rounded, pill }

enum SfLabelSize {
  small(16, AppTypography.fontSizeTiny, 4, 5),
  medium(20, AppTypography.fontSizeXs, 6, 7),
  large(24, AppTypography.fontSizeSm, 8, 9);

  const SfLabelSize(this.height, this.fontSize, this.radius, this.inset);
  final double height, fontSize, radius, inset;
}

@immutable
class SfLabelData {
  const SfLabelData({required this.label, this.tone = SfStatusTone.neutral});
  final String label;
  final SfStatusTone tone;
}

@immutable
class SfLabelStyle {
  const SfLabelStyle({
    this.foregroundColor,
    this.backgroundColor,
    this.borderColor,
    this.borderWidth,
    this.cornerRadius,
    this.padding,
    this.labelStyle,
    this.iconSize,
    this.spacing,
    this.material = SfSurfaceFinish.auto,
    this.materialBackdrop = true,
  });
  final Color? foregroundColor, backgroundColor, borderColor;
  final double? borderWidth, cornerRadius, iconSize, spacing;
  final EdgeInsetsGeometry? padding;
  final TextStyle? labelStyle;
  final SfSurfaceFinish material;
  final bool materialBackdrop;
}

/// Static taxonomy and status labels. Interactive selections use SfChip.
class SfLabel extends StatelessWidget {
  const SfLabel({
    super.key,
    required String label,
    SfStatusTone tone = SfStatusTone.neutral,
    this.leading,
    this.trailing,
    this.variant = SfLabelVariant.tonal,
    this.shape = SfLabelShape.rounded,
    this.size = SfLabelSize.medium,
    this.style,
    this.semanticsLabel,
  }) : _label = label,
       _tone = tone,
       _data = null;
  const SfLabel.fromData({
    super.key,
    required SfLabelData data,
    this.leading,
    this.trailing,
    this.variant = SfLabelVariant.tonal,
    this.shape = SfLabelShape.rounded,
    this.size = SfLabelSize.medium,
    this.style,
    this.semanticsLabel,
  }) : _data = data,
       _label = null,
       _tone = null;
  final String? _label, semanticsLabel;
  final SfStatusTone? _tone;
  final SfLabelData? _data;
  String get label => _data?.label ?? _label!;
  SfStatusTone get tone => _data?.tone ?? _tone!;
  final Widget? leading, trailing;
  final SfLabelVariant variant;
  final SfLabelShape shape;
  final SfLabelSize size;
  final SfLabelStyle? style;
  @override
  Widget build(BuildContext context) {
    final accent = sfStatusToneColor(context, tone);
    final plain = variant == SfLabelVariant.plain;
    final filled = variant == SfLabelVariant.filled;
    final fill =
        style?.backgroundColor ??
        switch (variant) {
          SfLabelVariant.tonal => accent.withValues(
            alpha: Theme.of(context).brightness == Brightness.dark ? .18 : .11,
          ),
          SfLabelVariant.filled => accent,
          _ => Colors.transparent,
        };
    final ink =
        style?.foregroundColor ?? (filled ? contrastingInk(fill) : accent);
    final border =
        style?.borderColor ??
        (variant == SfLabelVariant.outlined
            ? accent.withValues(alpha: .52)
            : null);
    final finish = plain
        ? SfSurfaceFinish.flat
        : (style?.material ?? SfSurfaceFinish.auto).resolve(
            context,
            automatic: variant == SfLabelVariant.outlined
                ? SfSurfaceFinish.flat
                : SfSurfaceFinish.soft,
          );
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.durationStandard;
    final radius =
        style?.cornerRadius ??
        (shape == SfLabelShape.pill ? AppRadius.radiusFull : size.radius);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: semanticsLabel ?? label,
      child: AppMotionBuilder<Decoration>(
        duration: duration,
        curve: AppMotion.dialogDecelerate,
        tween: DecorationTween(
          end: ShapeDecoration(
            color: fill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: border == null
                  ? BorderSide.none
                  : BorderSide(color: border, width: style?.borderWidth ?? 1),
            ),
          ),
        ),
        builder: (context, decoration, child) {
          final surface = decoration as ShapeDecoration;
          final shape = surface.shape as OutlinedBorder;
          return DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: ShapeDecoration(shape: shape),
            child: SfSurfaceLayer(
              material: finish,
              backdrop: style?.materialBackdrop ?? true,
              shape: shape.copyWith(side: BorderSide.none),
              color: surface.color!,
              child: child!,
            ),
          );
        },
        child: AppMotionBuilder<TextStyle>(
          duration: duration,
          curve: AppMotion.dialogDecelerate,
          tween: TextStyleTween(
            end: context.appTextStyles.contentLabel
                .copyWith(
                  fontSize: size.fontSize,
                  height: AppTypography.lineHeightTitle,
                )
                .merge(style?.labelStyle)
                .copyWith(color: ink),
          ),
          builder: (context, textStyle, _) => DefaultTextStyle(
            style: textStyle,
            child: IconTheme.merge(
              data: IconThemeData(
                color: textStyle.color,
                size: style?.iconSize ?? size.fontSize + 2,
              ),
              child: FeedbackTransition(
                slide: .18,
                alignment: AlignmentDirectional.centerStart,
                child: Container(
                  key: ValueKey((
                    label,
                    leading?.key,
                    trailing?.key,
                    leading is Icon ? (leading as Icon).icon : null,
                    trailing is Icon ? (trailing as Icon).icon : null,
                  )),
                  constraints: BoxConstraints(minHeight: size.height),
                  padding:
                      style?.padding ??
                      EdgeInsets.symmetric(horizontal: plain ? 0 : size.inset),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    widthFactor: 1,
                    heightFactor: 1,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: style?.spacing ?? AppSpacing.space4,
                      children: [
                        ?leading,
                        Flexible(
                          child: Text(
                            label,
                            style: textStyle,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
