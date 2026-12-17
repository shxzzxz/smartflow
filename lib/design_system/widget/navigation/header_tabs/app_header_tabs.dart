import 'package:smartflow/design_system/widget/action/segmented_button/sf_segmented_button.dart';
import 'package:flutter/material.dart';

/// 页头中间的 Tab，跟随顶部外观并与 TabBarView 的控制器同步。
class AppHeaderTabs extends StatelessWidget {
  const AppHeaderTabs({required this.labels, super.key, this.controller});

  final List<String> labels;
  final TabController? controller;

  @override
  Widget build(BuildContext context) {
    final tabController = controller ?? DefaultTabController.of(context);
    assert(tabController.length == labels.length);
    return AnimatedBuilder(
      animation: tabController,
      builder: (context, _) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SfSegmentedButton<int>(
          header: true,
          segments: [
            for (var i = 0; i < labels.length; i++)
              SfSegment(value: i, label: labels[i]),
          ],
          selected: tabController.index,
          onChanged: tabController.animateTo,
        ),
      ),
    );
  }
}
