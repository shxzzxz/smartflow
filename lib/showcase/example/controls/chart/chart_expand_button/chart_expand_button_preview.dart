import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/chart.dart';

import '../cartesian_chart/cartesian_chart_preview.dart';

class ChartExpandButtonPreview extends StatelessWidget {
  const ChartExpandButtonPreview({super.key});

  @override
  Widget build(BuildContext context) => AppChartExpandButton(
    tooltip: '放大图表',
    onTap: () => openAppChartExpanded(
      context,
      reservedHeight: AppChartGeometry.interactiveLegendReservedHeight,
      chartBuilder: (height) => CartesianChartPreview(height: height),
    ),
  );
}
