import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';

class SegmentPlayground extends StatefulWidget {
  const SegmentPlayground({super.key});
  @override
  State<SegmentPlayground> createState() => _SegmentPlaygroundState();
}

class _SegmentPlaygroundState extends State<SegmentPlayground> {
  var _variant = AppSegmentedControlVariant.filled;
  var _layout = AppSegmentedControlLayout.compact;
  var _disabled = false;
  var _selected = 0;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _variant = AppSegmentedControlVariant.filled;
      _layout = AppSegmentedControlLayout.compact;
      _disabled = false;
      _selected = 0;
    }),
    preview: AppSlidingSegmentedControl<int>(
      key: const ValueKey('playground-segment'),
      variant: _variant,
      layout: _layout,
      segments: const [
        AppSegment(value: 0, label: '本月'),
        AppSegment(value: 1, label: '年度'),
        AppSegment(value: 2, label: '自定义'),
      ],
      selected: _selected,
      onChanged: _disabled
          ? null
          : (value) => setState(() => _selected = value),
    ),
    controls: [
      ShowcaseChoice<AppSegmentedControlVariant>(
        label: '变体',
        property: 'variant',
        value: _variant,
        controlKey: const ValueKey('playground-variant'),
        options: {
          for (final value in AppSegmentedControlVariant.values)
            value: value.name,
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseChoice<AppSegmentedControlLayout>(
        label: '布局',
        property: 'layout',
        value: _layout,
        options: {
          for (final value in AppSegmentedControlLayout.values)
            value: value.name,
        },
        onChanged: (value) => setState(() => _layout = value),
      ),
      ShowcaseChoice<int>(
        label: '选中值',
        property: 'selected',
        value: _selected,
        options: const {0: '本月', 1: '年度', 2: '自定义'},
        onChanged: (value) => setState(() => _selected = value),
      ),
      ShowcaseToggle(
        key: const ValueKey('playground-disabled'),
        label: '禁用',
        property: 'onChanged',
        value: _disabled,
        onChanged: (value) => setState(() => _disabled = value),
      ),
    ],
  );
}
