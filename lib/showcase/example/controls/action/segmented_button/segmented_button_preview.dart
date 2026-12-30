import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

class SegmentedButtonPreview extends StatefulWidget {
  const SegmentedButtonPreview({super.key});

  @override
  State<SegmentedButtonPreview> createState() => _SegmentedButtonPreviewState();
}

class _SegmentedButtonPreviewState extends State<SegmentedButtonPreview> {
  final _selected = <SfSegmentLayout, int>{};

  int _grid = 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: _segments(),
  );

  List<Widget> _segments() => [
    for (final layout in SfSegmentLayout.values)
      showcaseGroup(
        switch (layout) {
          SfSegmentLayout.compact => '紧凑等宽',
          SfSegmentLayout.expanded => '等宽铺满',
          SfSegmentLayout.intrinsic => '按内容分配',
        },
        [
          Center(
            child: SfSegmentedButton<int>(
              segments: const [
                SfSegment(value: 0, label: '周'),
                SfSegment(value: 1, label: '月'),
                SfSegment(value: 2, label: '自定义'),
              ],
              layout: layout,
              selected: _selected[layout] ?? 0,
              onChanged: (v) => setState(() => _selected[layout] = v),
            ),
          ),
        ],
      ),
    showcaseGroup('图标与禁用项', [
      SfSegmentedButton<int>(
        segments: const [
          SfSegment(value: 0, label: '列表', icon: Icons.list_rounded),
          SfSegment(value: 1, label: '网格', icon: Icons.grid_view_rounded),
          SfSegment(
            value: 2,
            label: '地图',
            icon: Icons.map_outlined,
            enabled: false,
          ),
        ],
        layout: SfSegmentLayout.expanded,
        style: const SfButtonStyle.tonal(
          size: SfButtonSize.large,
          material: SfSurfaceFinish.glass,
        ),
        selected: _grid,
        onChanged: (v) => setState(() => _grid = v),
      ),
    ], background: ShowcaseBackground.landscape),
  ];
}
