import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../design_system/token/chart.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';
import 'package:smartflow/design_system/widget/chart/app_chart_card.dart';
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
    return AppChartCard(
      title: '对比趋势',
      showExpandIcon: true,
      expandedReservedHeight: AppChartGeometry.interactiveLegendReservedHeight,
      trailing: AppSlidingSegmentedControl<StatisticsComparisonMetric>(
        key: const ValueKey('statistics-comparison-metric'),
        segments: const [
          AppSegment(value: StatisticsComparisonMetric.expense, label: '支出'),
          AppSegment(value: StatisticsComparisonMetric.income, label: '收入'),
        ],
        selected: control.comparisonMetric,
        onChanged: notifier.selectComparisonMetric,
      ),
      chart: StatisticsComparisonTrendChart(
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
      expandedChartBuilder: (height) => StatisticsComparisonTrendChart(
        from: cashflow.from,
        until: cashflow.until,
        comparisonFrom: comparison.from,
        comparisonUntil: comparison.until,
        currentDailySummaries: cashflow.dailySummaries,
        comparisonDailySummaries: comparison.dailySummaries,
        metric: control.comparisonMetric,
        comparisonLabel: comparison.label,
        height: height,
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
    return AppChartCard(
      title: '收支统计',
      showExpandIcon: true,
      expandedReservedHeight: AppChartGeometry.interactiveLegendReservedHeight,
      trailing: AppSlidingSegmentedControl<CashflowChartForm>(
        key: const ValueKey('statistics-cashflow-form'),
        segments: const [
          AppSegment(value: CashflowChartForm.bar, label: '柱状'),
          AppSegment(value: CashflowChartForm.line, label: '曲线'),
        ],
        selected: control.chartForm,
        onChanged: notifier.selectChartForm,
      ),
      chart: StatisticsCashflowChart(
        key: const ValueKey('statistics-cashflow-chart'),
        from: cashflow.from,
        until: cashflow.until,
        dailySummaries: cashflow.dailySummaries,
        form: control.chartForm,
      ),
      expandedChartBuilder: (height) => StatisticsCashflowChart(
        from: cashflow.from,
        until: cashflow.until,
        dailySummaries: cashflow.dailySummaries,
        form: control.chartForm,
        height: height,
      ),
    );
  }
}

class StatisticsBalanceSection extends StatelessWidget {
  const StatisticsBalanceSection({required this.balance, super.key});

  final StatisticsBalanceTrendPresentation balance;

  @override
  Widget build(BuildContext context) {
    return AppChartCard(
      title: '资产走势',
      showExpandIcon: true,
      expandedReservedHeight: AppChartGeometry.interactiveLegendReservedHeight,
      chart: StatisticsBalanceTrendChart(points: balance.points),
      expandedChartBuilder: (height) =>
          StatisticsBalanceTrendChart(points: balance.points, height: height),
    );
  }
}

class StatisticsWeekdaySection extends StatelessWidget {
  const StatisticsWeekdaySection({required this.cashflow, super.key});

  final StatisticsCashflowTrendPresentation cashflow;

  @override
  Widget build(BuildContext context) {
    return AppChartCard(
      title: '支出习惯',
      subtitle: '按星期 · 日均支出',
      chart: StatisticsWeekdayChart(dailySummaries: cashflow.dailySummaries),
      expandedChartBuilder: (height) => StatisticsWeekdayChart(
        dailySummaries: cashflow.dailySummaries,
        height: height,
      ),
    );
  }
}
