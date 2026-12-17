import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/chart.dart';

import '../cartesian_chart/cartesian_chart_preview.dart';

class ChartCardPreview extends StatelessWidget {
  const ChartCardPreview({super.key});

  @override
  Widget build(BuildContext context) => AppChartCard(
    title: '系列趋势',
    showExpandIcon: true,
    expandedReservedHeight: AppChartGeometry.interactiveLegendReservedHeight,
    chart: const CartesianChartPreview(),
    expandedChartBuilder: (height) => CartesianChartPreview(height: height),
  );
}
