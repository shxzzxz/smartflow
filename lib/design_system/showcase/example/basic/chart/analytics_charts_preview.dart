import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/chart/app_chart_card.dart';
import 'package:smartflow/design_system/widget/chart/app_cartesian_chart.dart';
import 'package:smartflow/design_system/widget/chart/app_chart_empty_state.dart';
import 'package:smartflow/design_system/widget/chart/app_donut_chart.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/chart.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class AnalyticsChartsPreview extends StatefulWidget {
  const AnalyticsChartsPreview({super.key});
  @override
  State<AnalyticsChartsPreview> createState() => _AnalyticsChartsPreviewState();
}

class _AnalyticsChartsPreviewState extends State<AnalyticsChartsPreview> {
  @override
  Widget build(BuildContext context) => _analyticsChartsPreview();

  Widget _analyticsChartsPreview() {
    final chartColors = Theme.of(context).extension<AppThemeExtension>()!;
    return Column(
      spacing: AppSpacing.space16,
      children: [
        PreviewBackdrop(
          child: AppChartCard(
            title: '系列趋势',
            showExpandIcon: true,
            expandedReservedHeight:
                AppChartGeometry.interactiveLegendReservedHeight,
            chart: _showcaseCartesianChart(chartColors),
            expandedChartBuilder: (height) =>
                _showcaseCartesianChart(chartColors, height: height),
          ),
        ),
        AppDonutChart(
          slices: [
            AppDonutSlice(
              label: '类别一',
              value: 60,
              formattedValue: '600.00',
              color: chartColors.chart1,
            ),
            AppDonutSlice(
              label: '类别二',
              value: 40,
              formattedValue: '400.00',
              color: chartColors.chart2,
            ),
          ],
          centerLabel: '合计',
          centerValue: '1,000.00',
        ),
        const AppChartEmptyState(message: '区间内暂无数据'),
      ],
    );
  }

  Widget _showcaseCartesianChart(
    AppThemeExtension chartColors, {
    double? height,
  }) {
    return AppCartesianChart(
      data: AppCartesianChartData(
        axisPoints: const [
          AppChartAxisPoint(x: 0, label: '1日'),
          AppChartAxisPoint(x: 1, label: '8日'),
          AppChartAxisPoint(x: 2, label: '15日'),
          AppChartAxisPoint(x: 3, label: '22日'),
        ],
        series: [
          AppChartSeries(
            label: '系列一',
            color: chartColors.chart1,
            points: const [
              AppChartPoint(x: 0, value: 1200, formattedValue: '1,200.00'),
              AppChartPoint(x: 1, value: 1800, formattedValue: '1,800.00'),
              AppChartPoint(x: 2, value: 1500, formattedValue: '1,500.00'),
              AppChartPoint(x: 3, value: 2400, formattedValue: '2,400.00'),
            ],
          ),
          AppChartSeries(
            label: '系列二',
            color: chartColors.chart2,
            points: const [
              AppChartPoint(x: 0, value: 800, formattedValue: '800.00'),
              AppChartPoint(x: 1, value: 1400, formattedValue: '1,400.00'),
              AppChartPoint(x: 2, value: 900, formattedValue: '900.00'),
              AppChartPoint(x: 3, value: 1600, formattedValue: '1,600.00'),
            ],
          ),
        ],
      ),
      form: AppCartesianChartForm.line,
      showLegend: true,
      height: height ?? AppChartGeometry.primaryPlotHeight,
    );
  }
}
