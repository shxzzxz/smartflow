import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter/material.dart';

import '../view_model/statistics_view_model.dart';

/// 统计页头中间的受控 Tab，跟随顶部外观并表达页面级视图切换。
class StatisticsViewSwitcher extends StatelessWidget {
  const StatisticsViewSwitcher({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final StatisticsViewType selected;
  final ValueChanged<StatisticsViewType> onChanged;

  @override
  Widget build(BuildContext context) {
    return SfSegmentedButton<StatisticsViewType>(
      key: const ValueKey('statistics-view-switcher'),
      header: true,
      overflow: SfSegmentOverflow.menu,
      selected: selected,
      onChanged: onChanged,
      segments: [
        for (final view in StatisticsViewType.values)
          SfSegment(value: view, label: view.label),
      ],
    );
  }
}
