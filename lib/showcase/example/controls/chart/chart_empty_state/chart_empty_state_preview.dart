import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class ChartEmptyStatePreview extends StatelessWidget {
  const ChartEmptyStatePreview({super.key});

  @override
  Widget build(BuildContext context) =>
      const AppChartEmptyState(message: '区间内暂无数据');
}
