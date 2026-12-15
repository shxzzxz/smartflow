import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';

class SegmentedControlPreview extends StatefulWidget {
  const SegmentedControlPreview({super.key});
  @override
  State<SegmentedControlPreview> createState() =>
      _SegmentedControlPreviewState();
}

class _SegmentedControlPreviewState extends State<SegmentedControlPreview> {
  var _selectedSegment = 0;
  var _selectedSlidingSegment = 0;

  @override
  Widget build(BuildContext context) => _segmentedControlPreview();

  Widget _segmentedControlPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space12,
      children: [
        AppSlidingSegmentedControl<int>(
          variant: AppSegmentedControlVariant.translucent,
          layout: AppSegmentedControlLayout.expanded,
          segments: const [
            AppSegment(value: 0, label: '本月'),
            AppSegment(value: 1, label: '年度'),
            AppSegment(value: 2, label: '自定义'),
          ],
          selected: _selectedSegment,
          onChanged: (value) => setState(() => _selectedSegment = value),
        ),
        AppSlidingSegmentedControl<int>(
          segments: const [
            AppSegment(value: 0, label: '本月'),
            AppSegment(value: 1, label: '年度'),
            AppSegment(value: 2, label: '自定义'),
          ],
          selected: _selectedSegment,
          onChanged: (value) => setState(() => _selectedSegment = value),
        ),
        AppSlidingSegmentedControl<int>(
          segments: const [
            AppSegment(value: 0, label: '支出'),
            AppSegment(value: 1, label: '收入'),
            AppSegment(value: 2, label: '对比'),
          ],
          selected: _selectedSlidingSegment,
          onChanged: (value) => setState(() => _selectedSlidingSegment = value),
        ),
      ],
    );
  }
}
