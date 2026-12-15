import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';

class SelectFormRowPreview extends StatefulWidget {
  const SelectFormRowPreview({super.key});
  @override
  State<SelectFormRowPreview> createState() => _SelectFormRowPreviewState();
}

class _SelectFormRowPreviewState extends State<SelectFormRowPreview> {
  var _selectedOption = '选项一';

  @override
  Widget build(BuildContext context) => _selectFormRowPreview();

  Widget _selectFormRowPreview() {
    return AppPlainFormSection(
      children: [
        const AppPlainSelectFormRow<String>(
          label: '未选状态',
          value: null,
          placeholder: '请选择选项',
        ),
        AppPlainSelectFormRow<String>(
          label: '选中状态',
          value: _selectedOption,
          valueText: _selectedOption,
          placeholder: '选择选项',
          onTap: (onSelected) {
            onSelected(_selectedOption == '选项一' ? '选项二' : '选项一');
          },
          onChanged: (value) {
            if (value == null) return;
            setState(() => _selectedOption = value);
          },
        ),
        const AppPlainSelectFormRow<String>(
          label: '禁用状态',
          value: '选项二',
          valueText: '选项二',
          placeholder: '选择选项',
          enabled: false,
        ),
      ],
    );
  }
}
