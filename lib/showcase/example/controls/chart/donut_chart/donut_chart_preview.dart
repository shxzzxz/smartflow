import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';

class DonutChartPreview extends StatelessWidget {
  const DonutChartPreview({super.key});
  @override
  Widget build(BuildContext context) {
    final chartColors = Theme.of(context).extension<AppThemeExtension>()!;
    return AppDonutChart(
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
    );
  }
}
