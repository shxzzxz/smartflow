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

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      AppChoiceChipGroup<int?>(
        size: AppChoiceChipSize.compact,
        options: const [
          AppChoiceChipOption(value: null, label: '全部'),
          AppChoiceChipOption(value: 0, label: '医疗险'),
          AppChoiceChipOption(value: 1, label: '意外险'),
          AppChoiceChipOption(value: 2, label: '重疾险'),
          AppChoiceChipOption(value: 3, label: '寿险'),
        ],
        selected: _filter,
        onChanged: (value) => setState(() => _filter = value),
      ),
      ShowcaseState(
        label: '禁用',
        child: AppChoiceChipGroup<int>(
          layout: AppChoiceChipLayout.equalWidth,
          options: const [
            AppChoiceChipOption(value: 0, label: '经典'),
            AppChoiceChipOption(value: 1, label: '玻璃'),
          ],
          selected: 0,
          onChanged: null,
        ),
      ),
    ],
  );
}
