import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';

enum SfMetricLayout { labelAbove, labelBelow, inline }

enum SfMetricSize {
  small(
    AppTypography.fontSizeXs,
    AppTypography.fontSizeMdLarge,
    AppTypography.fontSizeCompact,
  ),
  medium(
    AppTypography.fontSizeSmCompact,
    AppTypography.fontSizeXl,
    AppTypography.fontSizeXs,
  ),
  large(AppTypography.fontSizeSm, 30, AppTypography.fontSizeSm),
  extraLarge(AppTypography.fontSizeMdLarge, 40, AppTypography.fontSizeMdLarge);

  const SfMetricSize(this._label, this._value, this._unit);
  final double _label, _value, _unit;
}

@immutable
class SfMetricStyle {
  const SfMetricStyle({
    this.foregroundColor,
    this.labelStyle,
    this.valueStyle,
    this.unitStyle,
    this.supportingStyle,
  });

  final Color? foregroundColor;
  final TextStyle? labelStyle, valueStyle, unitStyle, supportingStyle;
}

/// A label and value with optional units, adornments, and supporting content.
class SfMetric extends StatelessWidget {
  const SfMetric({
    super.key,
    required this.label,
    required this.value,
    this.unit,
    this.leading,
    this.trailing,
    this.supporting,
    this.layout = SfMetricLayout.labelAbove,
    this.size = SfMetricSize.medium,
    this.alignment = CrossAxisAlignment.start,
    this.style,
  }) : assert(
         alignment == CrossAxisAlignment.start ||
             alignment == CrossAxisAlignment.center ||
             alignment == CrossAxisAlignment.end,
       );

  final String label;
  final Widget value;
  final String? unit;
  final Widget? leading, trailing, supporting;
  final SfMetricLayout layout;
  final SfMetricSize size;
  final CrossAxisAlignment alignment;
  final SfMetricStyle? style;

  @override
  Widget build(BuildContext context) {
    final styles = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    final foreground = style?.foregroundColor;
    final textAlign = switch (alignment) {
      CrossAxisAlignment.center => TextAlign.center,
      CrossAxisAlignment.end => TextAlign.end,
      _ => TextAlign.start,
    };
    final overflowAlignment = switch (alignment) {
      CrossAxisAlignment.center => OverflowBarAlignment.center,
      CrossAxisAlignment.end => OverflowBarAlignment.end,
      _ => OverflowBarAlignment.start,
    };
    final wrapAlignment = switch (alignment) {
      CrossAxisAlignment.center => WrapAlignment.center,
      CrossAxisAlignment.end => WrapAlignment.end,
      _ => WrapAlignment.start,
    };
    final labelText = Text(
      label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: styles.metricLabel
          .copyWith(
            color: foreground ?? colors.onSurfaceVariant,
            fontSize: size._label,
          )
          .merge(style?.labelStyle),
    );
    final valueStyle = styles.metricValue
        .copyWith(color: foreground ?? colors.onSurface, fontSize: size._value)
        .merge(style?.valueStyle);
    final supportingStyle = styles.metricSupporting.copyWith(
      color: foreground ?? colors.onSurfaceVariant,
    );
    final valueContent = DefaultTextStyle(
      style: valueStyle,
      textAlign: textAlign,
      child: value,
    );
    final valueWithUnit = switch (unit) {
      final unit? => Text.rich(
        TextSpan(
          children: [
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: valueContent,
            ),
            const TextSpan(text: ' '),
            WidgetSpan(
              alignment: PlaceholderAlignment.baseline,
              baseline: TextBaseline.alphabetic,
              child: Text(
                unit,
                style: supportingStyle
                    .copyWith(fontSize: size._unit)
                    .merge(style?.unitStyle),
              ),
            ),
          ],
        ),
        textAlign: textAlign,
        // The content slots already use the ambient text scaler.
        textScaler: TextScaler.noScaling,
        style: supportingStyle,
      ),
      null => valueContent,
    };
    return Semantics(
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment,
        spacing: AppSpacing.space4,
        children: [
          ?leading,
          switch (layout) {
            SfMetricLayout.inline => LayoutBuilder(
              builder: (context, constraints) => OverflowBar(
                alignment: constraints.hasBoundedWidth
                    ? MainAxisAlignment.spaceBetween
                    : null,
                overflowAlignment: overflowAlignment,
                spacing: AppSpacing.space12,
                overflowSpacing: AppSpacing.space4,
                children: [labelText, valueWithUnit, ?trailing],
              ),
            ),
            SfMetricLayout.labelAbove || SfMetricLayout.labelBelow => Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: alignment,
              spacing: AppSpacing.space4,
              children: [
                if (layout == SfMetricLayout.labelAbove) labelText,
                if (trailing case final trailing?)
                  Wrap(
                    alignment: wrapAlignment,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.space6,
                    runSpacing: AppSpacing.space4,
                    children: [valueWithUnit, trailing],
                  )
                else
                  valueWithUnit,
                if (layout == SfMetricLayout.labelBelow) labelText,
              ],
            ),
          },
          if (supporting case final supporting?)
            DefaultTextStyle(
              style: supportingStyle.merge(style?.supportingStyle),
              textAlign: textAlign,
              child: supporting,
            ),
        ],
      ),
    );
  }
}
