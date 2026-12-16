import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/menu/app_dropdown.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';

class DropdownPreview extends StatefulWidget {
  const DropdownPreview({super.key});
  @override
  State<DropdownPreview> createState() => _DropdownPreviewState();
}

class _DropdownPreviewState extends State<DropdownPreview> {
  var _dropdownValue = '月';

  @override
  Widget build(BuildContext context) => _dropdownPreview();

  Widget _dropdownPreview() {
    return Row(
      children: [
        AppDropdown<String>(
          tooltip: '选择粒度',
          options: const [
            AppSelectOption(value: '年', label: '年'),
            AppSelectOption(value: '月', label: '月'),
            AppSelectOption(value: '日', label: '日'),
          ],
          value: _dropdownValue,
          onChanged: (value) => setState(() => _dropdownValue = value),
        ),
        const SizedBox(width: AppSpacing.space12),
        Text(
          '当前：$_dropdownValue',
          style: context.appTextStyles.formValueEmphasis,
        ),
      ],
    );
  }
}
