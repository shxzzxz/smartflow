import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class ChoiceChipGroupPreview extends StatefulWidget {
  const ChoiceChipGroupPreview({super.key});
  @override
  State<ChoiceChipGroupPreview> createState() => _ChoiceChipGroupPreviewState();
}

class _ChoiceChipGroupPreviewState extends State<ChoiceChipGroupPreview> {
  int? _filter;
  Set<String> _selected = {'餐饮', '交通'};
  static const _labels = ['餐饮', '交通', '购物', '旅行', '居家', '娱乐', '运动', '其他'];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      SfChipGroup<int?>.single(
        style: SfChipStyle(size: SfChipSize.small),
        options: const [
          SfChipOption(value: null, label: '全部'),
          SfChipOption(value: 0, label: '医疗险'),
          SfChipOption(value: 1, label: '意外险'),
          SfChipOption(value: 2, label: '重疾险'),
          SfChipOption(value: 3, label: '寿险'),
        ],
        selected: _filter,
        onChanged: (value) => setState(() => _filter = value),
      ),
      ShowcaseState(
        label: '多选 · 最多三项',
        child: SfChipGroup<String>.multiple(
          options: [
            for (final label in _labels)
              SfChipOption(value: label, label: label),
          ],
          selected: _selected,
          maxSelections: 3,
          collapsedMaxRows: 2,
          onChanged: (value) => setState(() => _selected = value),
        ),
      ),
      ShowcaseState(
        label: '禁用',
        child: SfChipGroup<int>.single(
          layout: SfChipLayout.equalWidth,
          options: const [
            SfChipOption(value: 0, label: '经典'),
            SfChipOption(value: 1, label: '玻璃'),
          ],
          selected: 0,
          onChanged: null,
        ),
      ),
    ],
  );
}
