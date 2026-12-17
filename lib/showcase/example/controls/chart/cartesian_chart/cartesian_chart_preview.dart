import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/chart.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class CartesianChartPreview extends StatelessWidget {
  const CartesianChartPreview({
    super.key,
    this.height,
    this.form = AppCartesianChartForm.line,
  });
  final double? height;
  final AppCartesianChartForm form;

  @override
  Widget build(BuildContext context) {
    final chartColors = Theme.of(context).extension<AppThemeExtension>()!;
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
      form: form,
      showLegend: true,
      height: height ?? AppChartGeometry.primaryPlotHeight,
    );
  }
}

class ChartComparisonPreview extends StatelessWidget {
  const ChartComparisonPreview({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    spacing: AppSpacing.space16,
    children: [
      CartesianChartPreview(),
      CartesianChartPreview(form: AppCartesianChartForm.bar),
    ],
  );
}
