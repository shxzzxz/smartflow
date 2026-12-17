import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/design_system/widget/form/app_plain_choice_chip_form_row.dart';
import 'package:smartflow/design_system/widget/selection/app_choice_chip_group.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';

class ChoiceFormRowsPreview extends StatefulWidget {
  const ChoiceFormRowsPreview({super.key});
  @override
  State<ChoiceFormRowsPreview> createState() => _ChoiceFormRowsPreviewState();
}

class _ChoiceFormRowsPreviewState extends State<ChoiceFormRowsPreview> {
  var _selectedCycle = 0;
  var _selectedTermUnit = 0;
  var _alignment = 0;

  @override
  Widget build(BuildContext context) => _choiceFormRowsPreview();

  Widget _choiceFormRowsPreview() {
    return AppPlainFormSection(
      children: [
        AppPlainSelectMenuFormRow<int>(
          label: '默认选择',
          value: _selectedCycle,
          options: const [
            AppSelectOption(value: 0, label: '每月'),
            AppSelectOption(value: 1, label: '每周'),
          ],
          onChanged: (value) => setState(() => _selectedCycle = value),
        ),
        AppPlainSelectMenuFormRow<int>(
          label: '错误状态',
          value: _selectedCycle,
          options: const [
            AppSelectOption(value: 0, label: '每月'),
            AppSelectOption(value: 1, label: '每周'),
          ],
          requiredIndicator: true,
          validator: (_) => '请选择账期',
          autovalidateMode: AutovalidateMode.always,
          onChanged: (value) => setState(() => _selectedCycle = value),
        ),
        const AppPlainSelectMenuFormRow<int>(
          label: '禁用状态',
          value: 0,
          options: [
            AppSelectOption(value: 0, label: '每月'),
            AppSelectOption(value: 1, label: '每周'),
          ],
          enabled: false,
        ),
        AppPlainSegmentedFormRow<int>(
          label: '默认分段',
          value: _selectedTermUnit,
          segments: const [
            AppSegment(value: 0, label: '期'),
            AppSegment(value: 1, label: '月'),
          ],
          onChanged: (value) => setState(() => _selectedTermUnit = value),
        ),
        const AppPlainSegmentedFormRow<int>(
          label: '禁用分段',
          value: 0,
          segments: [
            AppSegment(value: 0, label: '期'),
            AppSegment(value: 1, label: '月'),
          ],
          onChanged: null,
        ),
        AppPlainChoiceChipFormRow<int>(
          label: '对齐方式',
          value: _alignment,
          options: const [
            AppChoiceChipOption(value: 0, label: '左对齐'),
            AppChoiceChipOption(value: 1, label: '居中'),
            AppChoiceChipOption(value: 2, label: '右对齐'),
          ],
          onChanged: (value) => setState(() => _alignment = value),
        ),
        const AppPlainChoiceChipFormRow<int>(
          label: '禁用胶囊',
          reservedRows: 1,
          value: 1,
          options: [
            AppChoiceChipOption(value: 0, label: '按月'),
            AppChoiceChipOption(value: 1, label: '按年'),
          ],
        ),
      ],
    );
  }
}
