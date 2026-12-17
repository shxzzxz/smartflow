import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

enum AppMetricSize { regular, emphasized }

enum AppMetricLabelPosition { above, below }

/// 标签和值的通用组合；内容槽可承载金额组件，保留其财务语义。
class AppMetric extends StatelessWidget {
  const AppMetric({
    required this.label,
    required this.value,
    super.key,
    this.unit,
    this.supportingText,
    this.leading,
    this.foregroundColor,
    this.size = AppMetricSize.regular,
    this.labelPosition = AppMetricLabelPosition.above,
    this.alignment = CrossAxisAlignment.start,
  }) : assert(
         alignment == CrossAxisAlignment.start ||
             alignment == CrossAxisAlignment.center ||
             alignment == CrossAxisAlignment.end,
       );

  final String label;
  final Widget value;
  final String? unit;
  final String? supportingText;
  final Widget? leading;
  final Color? foregroundColor;
  final AppMetricSize size;
  final AppMetricLabelPosition labelPosition;
  final CrossAxisAlignment alignment;

  @override
  Widget build(BuildContext context) {
    final styles = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    final textAlign = switch (alignment) {
      CrossAxisAlignment.center => TextAlign.center,
      CrossAxisAlignment.end => TextAlign.end,
      _ => TextAlign.start,
    };
    final label = Text(
      this.label,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: styles.metricLabel.copyWith(
        color: foregroundColor ?? colors.onSurfaceVariant,
      ),
    );
    final valueStyle =
        (size == AppMetricSize.emphasized
                ? styles.metricValueEmphasized
                : styles.metricValue)
            .copyWith(color: foregroundColor ?? colors.onSurface);
    Widget valueContent = DefaultTextStyle(
      style: valueStyle,
      textAlign: textAlign,
      child: value,
    );
    if (unit case final unit?) {
      valueContent = Wrap(
        alignment: switch (alignment) {
          CrossAxisAlignment.center => WrapAlignment.center,
          CrossAxisAlignment.end => WrapAlignment.end,
          _ => WrapAlignment.start,
        },
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.space4,
        children: [
          valueContent,
          Text(
            unit,
            style: styles.metricSupporting.copyWith(
              color: foregroundColor ?? colors.onSurfaceVariant,
            ),
          ),
        ],
      );
    }
    return Semantics(
      container: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: alignment,
        children: [
          if (leading case final leading?) ...[
            leading,
            const SizedBox(height: AppSpacing.space6),
          ],
          if (labelPosition == AppMetricLabelPosition.above) ...[
            label,
            const SizedBox(height: AppSpacing.space4),
          ],
          valueContent,
          if (labelPosition == AppMetricLabelPosition.below) ...[
            const SizedBox(height: AppSpacing.space4),
            label,
          ],
          if (supportingText case final text?) ...[
            const SizedBox(height: AppSpacing.space4),
            Text(
              text,
              textAlign: textAlign,
              style: styles.metricSupporting.copyWith(
                color: foregroundColor ?? colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
