import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:smartflow/design_system/design_system.dart';
import '../presentation/statistics_period_presentation.dart';
import '../view_model/statistics_view_model.dart';
import 'statistics_charts.dart';

class StatisticsComparisonSection extends ConsumerWidget {
  const StatisticsComparisonSection({
    required this.comparison,
    required this.cashflow,
    required this.control,
    super.key,
  });

  final StatisticsComparisonPresentation comparison;
  final StatisticsCashflowTrendPresentation cashflow;
  final StatisticsControlState control;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(statisticsViewModelProvider.notifier);
    return SfCard(
      title: '对比趋势',
      trailing: SfSegmentedButton<StatisticsComparisonMetric>(
        key: const ValueKey('statistics-comparison-metric'),
        segments: const [
          SfSegment(value: StatisticsComparisonMetric.expense, label: '支出'),
          SfSegment(value: StatisticsComparisonMetric.income, label: '收入'),
        ],
        selected: control.comparisonMetric,
        onChanged: notifier.selectComparisonMetric,
      ),
      child: StatisticsComparisonTrendChart(
        key: const ValueKey('statistics-comparison-chart'),
        from: cashflow.from,
        until: cashflow.until,
        comparisonFrom: comparison.from,
        comparisonUntil: comparison.until,
        currentDailySummaries: cashflow.dailySummaries,
        comparisonDailySummaries: comparison.dailySummaries,
        metric: control.comparisonMetric,
        comparisonLabel: comparison.label,
        currency: comparison.cashflow.income.currency,
      ),
    );
  }
}

class StatisticsCashflowSection extends ConsumerWidget {
  const StatisticsCashflowSection({
    required this.cashflow,
    required this.control,
    super.key,
  });

  final StatisticsCashflowTrendPresentation cashflow;
  final StatisticsControlState control;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(statisticsViewModelProvider.notifier);
    return SfCard(
      title: '收支统计',
      trailing: SfSegmentedButton<CashflowChartForm>(
        key: const ValueKey('statistics-cashflow-form'),
        segments: const [
          SfSegment(value: CashflowChartForm.bar, label: '柱状'),
          SfSegment(value: CashflowChartForm.line, label: '曲线'),
        ],
        selected: control.chartForm,
        onChanged: notifier.selectChartForm,
      ),
      child: StatisticsCashflowChart(
        key: const ValueKey('statistics-cashflow-chart'),
        from: cashflow.from,
        until: cashflow.until,
        dailySummaries: cashflow.dailySummaries,
        form: control.chartForm,
      ),
    );
  }
}

class StatisticsBalanceSection extends StatelessWidget {
  const StatisticsBalanceSection({required this.balance, super.key});

  final StatisticsBalanceTrendPresentation balance;

  @override
  Widget build(BuildContext context) {
    return SfCard(
      title: '资产走势',
      child: StatisticsBalanceTrendChart(points: balance.points),
    );
  }
}

class StatisticsWeekdaySection extends StatelessWidget {
  const StatisticsWeekdaySection({required this.cashflow, super.key});

  final StatisticsCashflowTrendPresentation cashflow;

  @override
  Widget build(BuildContext context) {
    return SfCard(
      title: '支出习惯',
      description: '按星期 · 日均支出',
      child: StatisticsWeekdayChart(dailySummaries: cashflow.dailySummaries),
    );
  }
}
