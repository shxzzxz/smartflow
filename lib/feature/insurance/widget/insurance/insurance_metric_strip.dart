import 'package:flutter/material.dart';

import '../../../../design_system/token/component.dart';
import '../../../../design_system/token/spacing.dart';
import '../../../../design_system/widget/display/app_metric.dart';

class InsuranceMetric {
  const InsuranceMetric({
    required this.label,
    required this.value,
    this.unit,
    this.icon,
  });

  final String label;
  final String value;
  final String? unit;
  final IconData? icon;
}

class InsuranceMetricStrip extends StatelessWidget {
  const InsuranceMetricStrip({
    required this.metrics,
    super.key,
    this.showDividers = true,
  }) : assert(metrics.length > 0);

  final List<InsuranceMetric> metrics;
  final bool showDividers;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < metrics.length; index++) ...[
          Expanded(child: _MetricItem(metric: metrics[index])),
          if (index < metrics.length - 1 && showDividers)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space8,
              ),
              child: Container(
                width: AppComponentTokens.outlineWidth,
                height: AppSpacing.space48,
                color: colors.outlineVariant.withValues(
                  alpha: AppComponentTokens.mutedOutlineOpacity,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _MetricItem extends StatelessWidget {
  const _MetricItem({required this.metric});

  final InsuranceMetric metric;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      label: '${metric.label}，${metric.value}${metric.unit ?? ''}',
      excludeSemantics: true,
      child: AppMetric(
        label: metric.label,
        size: AppMetricSize.emphasized,
        alignment: CrossAxisAlignment.center,
        leading: metric.icon == null
            ? null
            : Icon(
                metric.icon,
                size: AppSpacing.space20,
                color: colors.primary,
              ),
        unit: metric.unit,
        value: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(metric.value, maxLines: 1),
        ),
      ),
    );
  }
}
