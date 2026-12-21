import 'package:flutter/material.dart';
import '../../../theme/app_text_styles.dart';
import '../../../token/motion.dart';
import '../../../token/radius.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import '../../feedback/feedback_transition.dart';
import '../../feedback/sf_status_tone.dart';

enum SfLabelVariant { tonal, filled, outlined, plain }

enum SfLabelShape { rounded, pill }

enum SfLabelSize {
  small(16, AppTypography.fontSizeTiny, 4, 5),
  medium(20, AppTypography.fontSizeXs, 6, 7),
  large(24, AppTypography.fontSizeSmCompact, 8, 9);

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
  });
  final Color? foregroundColor, backgroundColor, borderColor;
  final double? borderWidth, cornerRadius, iconSize, spacing;
  final EdgeInsetsGeometry? padding;
  final TextStyle? labelStyle;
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
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.dialogDecelerate,
        constraints: BoxConstraints(minHeight: size.height),
        padding:
            style?.padding ??
            EdgeInsets.symmetric(horizontal: plain ? 0 : size.inset),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius),
          border: border == null
              ? null
              : Border.all(color: border, width: style?.borderWidth ?? 1),
        ),
        child: AnimatedDefaultTextStyle(
          duration: duration,
          style: context.appTextStyles.contentLabel
              .copyWith(
                fontSize: size.fontSize,
                height: AppTypography.lineHeightTitle,
              )
              .merge(style?.labelStyle)
              .copyWith(color: ink),
          child: Builder(
            builder: (context) {
              final textStyle = DefaultTextStyle.of(context).style;
              return IconTheme.merge(
                data: IconThemeData(
                  color: textStyle.color,
                  size: style?.iconSize ?? size.fontSize + 2,
                ),
                child: FeedbackTransition(
                  child: Row(
                    key: ValueKey((
                      label,
                      leading?.key,
                      trailing?.key,
                      leading is Icon ? (leading as Icon).icon : null,
                      trailing is Icon ? (trailing as Icon).icon : null,
                    )),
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
              );
            },
          ),
        ),
      ),
    );
  }
}
