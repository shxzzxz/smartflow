import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../application/ledger/ledger_query_api.dart';
import '../../../core/money/money.dart';
import '../../../core/time/month_key.dart';
import '../../../design_system/theme/app_theme_extension.dart';
import '../../../design_system/token/chart.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

enum _BudgetTrendMetric { remaining, spent }

class BudgetTrendChart extends StatefulWidget {
  const BudgetTrendChart({
    required this.month,
    required this.progress,
    this.height = SfChartGeometry.secondaryPlotHeight,
    super.key,
  });

  final MonthKey month;
  final BudgetProgress progress;
  final double height;

  @override
  State<BudgetTrendChart> createState() => _BudgetTrendChartState();
}

class _BudgetTrendChartState extends State<BudgetTrendChart> {
  final Set<_BudgetTrendMetric> _visibleMetrics = {
    _BudgetTrendMetric.remaining,
    _BudgetTrendMetric.spent,
  };
  var _showPreviousMonth = false;
  var _showPreviousYear = false;

  bool get _hasVisibleMetrics =>
      _visibleMetrics.contains(_BudgetTrendMetric.remaining) ||
      _visibleMetrics.contains(_BudgetTrendMetric.spent);

  @override
  Widget build(BuildContext context) {
    final chartColors = Theme.of(context).extension<AppThemeExtension>()!;
    final axisDayCount = _axisDayCount();
    final currentPoints = _filledPoints(
      widget.progress.trend,
      targetDays: axisDayCount,
      initialRemaining: widget.progress.budget,
    );
    final previousMonthPoints = _filledPoints(
      widget.progress.previousMonthTrend,
      targetDays: axisDayCount,
      initialRemaining: widget.progress.budget,
    );
    final previousYearPoints = _filledPoints(
      widget.progress.previousYearTrend,
      targetDays: axisDayCount,
      initialRemaining: widget.progress.budget,
    );
    List<SfChartSeries> seriesFor(
      _BudgetTrendMetric metric, {
      required String label,
      required Color color,
      required Money originValue,
      required Money Function(_BudgetDayPoint point) value,
    }) {
      if (!_visibleMetrics.contains(metric)) return const [];
      return [
        _budgetSeries(
          label: label,
          color: color,
          points: currentPoints,
          originValue: originValue,
          value: value,
        ),
        if (_showPreviousMonth)
          _budgetSeries(
            label: '环比$label',
            color: color,
            points: previousMonthPoints,
            originValue: originValue,
            value: value,
            lineStyle: SfChartLineStyle.dashed,
          ),
        if (_showPreviousYear)
          _budgetSeries(
            label: '同比$label',
            color: color,
            points: previousYearPoints,
            originValue: originValue,
            value: value,
            lineStyle: SfChartLineStyle.dotted,
          ),
      ];
    }

    final series = [
      ...seriesFor(
        _BudgetTrendMetric.remaining,
        label: '余',
        color: chartColors.chart1,
        originValue: widget.progress.budget,
        value: (point) => point.remaining,
      ),
      ...seriesFor(
        _BudgetTrendMetric.spent,
        label: '支',
        color: chartColors.chart2,
        originValue: Money.zero(widget.progress.budget.currency),
        value: (point) => point.spent,
      ),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SfCartesianChart(
          data: SfCartesianChartData(
            axisPoints: [
              const SfChartAxisPoint(x: -1, label: '', showOnAxis: false),
              for (var day = 1; day <= axisDayCount; day++)
                SfChartAxisPoint(
                  x: (day - 1).toDouble(),
                  label: '$day日',
                  showOnAxis: day == 1 || day == 15 || day == axisDayCount,
                ),
            ],
            series: series,
          ),
          variant: SfCartesianChartVariant.line,
          height: widget.height,
          maxAxisLabels: 3,
          includeZero: true,
          emptyMessage: '请选择剩余或支出',
        ),
        const SizedBox(height: AppSpacing.space4),
        SfChartLegend(
          items: [
            SfChartLegendItem(
              key: const ValueKey('budget-trend-legend-remaining'),
              label: '余',
              color: chartColors.chart1,
              marker: SfChartLegendMarker.line,
              selected: _visibleMetrics.contains(_BudgetTrendMetric.remaining),
              onChanged: (show) =>
                  _setMetricVisible(_BudgetTrendMetric.remaining, show),
            ),
            SfChartLegendItem(
              key: const ValueKey('budget-trend-legend-spent'),
              label: '支',
              color: chartColors.chart2,
              marker: SfChartLegendMarker.line,
              selected: _visibleMetrics.contains(_BudgetTrendMetric.spent),
              onChanged: (show) =>
                  _setMetricVisible(_BudgetTrendMetric.spent, show),
            ),
            SfChartLegendItem(
              key: const ValueKey('budget-trend-legend-previous-month'),
              label: '环比',
              color: chartColors.chart1,
              secondaryColor: chartColors.chart2,
              marker: SfChartLegendMarker.dashed,
              selected: _showPreviousMonth,
              onChanged: (show) => setState(() => _showPreviousMonth = show),
            ),
            SfChartLegendItem(
              key: const ValueKey('budget-trend-legend-previous-year'),
              label: '同比',
              color: chartColors.chart1,
              secondaryColor: chartColors.chart2,
              marker: SfChartLegendMarker.dotted,
              selected: _showPreviousYear,
              onChanged: (show) => setState(() => _showPreviousYear = show),
            ),
          ],
        ),
      ],
    );
  }

  void _setMetricVisible(_BudgetTrendMetric metric, bool selected) {
    setState(() {
      if (selected) {
        _visibleMetrics.add(metric);
      } else {
        _visibleMetrics.remove(metric);
      }
    });
  }

  int _axisDayCount() {
    var dayCount = _daysInMonth(widget.month);
    if (_hasVisibleMetrics) {
      if (_showPreviousMonth) {
        dayCount = math.max(dayCount, _daysInMonth(widget.month.previous));
      }
      if (_showPreviousYear) {
        dayCount = math.max(dayCount, _daysInMonth(widget.month.previousYear));
      }
    }
    return dayCount;
  }
}

SfChartSeries _budgetSeries({
  required String label,
  required Color color,
  required List<_BudgetDayPoint> points,
  required Money originValue,
  required Money Function(_BudgetDayPoint point) value,
  SfChartLineStyle lineStyle = SfChartLineStyle.solid,
}) {
  return SfChartSeries(
    label: label,
    color: color,
    lineStyle: lineStyle,
    points: [
      SfChartPoint(
        x: -1,
        value: originValue.minorUnits / originValue.currency.scale,
        formattedValue: originValue.format(),
      ),
      for (final point in points)
        SfChartPoint(
          x: (point.day - 1).toDouble(),
          value: value(point).minorUnits / value(point).currency.scale,
          formattedValue: value(point).format(),
        ),
    ],
  );
}

List<_BudgetDayPoint> _filledPoints(
  List<BudgetTrendPoint> trend, {
  required int targetDays,
  required Money initialRemaining,
}) {
  final trendByDay = {for (final point in trend) point.date.day: point};
  var spent = Money.zero(initialRemaining.currency);
  var remaining = initialRemaining;
  final points = <_BudgetDayPoint>[];
  for (var day = 1; day <= targetDays; day++) {
    if (trendByDay[day] case final point?) {
      spent = point.spent;
      remaining = point.remaining;
    }
    points.add(_BudgetDayPoint(day: day, spent: spent, remaining: remaining));
  }
  return points;
}

class _BudgetDayPoint {
  const _BudgetDayPoint({
    required this.day,
    required this.spent,
    required this.remaining,
  });

  final int day;
  final Money spent;
  final Money remaining;
}

int _daysInMonth(MonthKey month) {
  return month.nextMonthStart.subtract(const Duration(days: 1)).day;
}
