import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/feature/shared/theme/finance_tone_color.dart';
import 'package:smartflow/feature/shared/widget/finance/adaptive_money_text.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';

class CashflowSummaryCard extends StatelessWidget {
  const CashflowSummaryCard({
    required this.summary,
    this.showCaptions = true,
    this.metricActions = const {},
    super.key,
  });

  final CashflowSummaryPresentation summary;
  final bool showCaptions;
  final Map<CashflowSummaryMetricKind, VoidCallback> metricActions;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<AppThemeExtension>()!;
    final metrics = summary.metrics;

    return LayoutBuilder(
      builder: (context, constraints) {
        final dividersWidth =
            (metrics.length - 1) * (AppSpacing.space12 * 2 + 1);
        final metricWidth =
            (constraints.maxWidth - AppSpacing.space16 * 2 - dividersWidth) /
            metrics.length;
        return AppSurface(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space16,
              vertical: AppSpacing.space16,
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  for (var i = 0; i < metrics.length; i++) ...[
                    if (i > 0)
                      _VerticalSummaryDivider(color: colors.outlineVariant),
                    Expanded(
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: metricActions[metrics[i].kind],
                          child: _SummaryMetric(
                            metric: metrics[i],
                            showCaption: showCaptions,
                            amountMaxWidth: metricWidth,
                            amountColor: financeToneColor(
                              colors,
                              financeColors,
                              metrics[i].tone,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _VerticalSummaryDivider extends StatelessWidget {
  const _VerticalSummaryDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space12,
        vertical: AppSpacing.space4,
      ),
      color: color.withValues(alpha: 0.6),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.metric,
    required this.showCaption,
    required this.amountColor,
    required this.amountMaxWidth,
  });

  final CashflowSummaryMetricPresentation metric;
  final bool showCaption;
  final Color amountColor;
  final double amountMaxWidth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = context.appTextStyles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          metric.label,
          style: textStyles.metricLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: AppSpacing.space6),
        SummaryMoneyText(
          money: metric.amount,
          style: textStyles.metricValue.copyWith(color: amountColor),
          maxWidth: amountMaxWidth,
        ),
        if (showCaption) ...[
          const SizedBox(height: AppSpacing.space6),
          Text(
            metric.caption,
            style: textStyles.metricSupporting.copyWith(
              color: colors.onSurfaceVariant,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }
}
