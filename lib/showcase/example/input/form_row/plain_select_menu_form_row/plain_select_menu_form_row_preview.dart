import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainSelectMenuFormRowPreview extends StatefulWidget {
  const PlainSelectMenuFormRowPreview({super.key});

  @override
  State<PlainSelectMenuFormRowPreview> createState() =>
      _PlainSelectMenuFormRowPreviewState();
}

class _PlainSelectMenuFormRowPreviewState
    extends State<PlainSelectMenuFormRowPreview> {
  var _selectedCycle = 0;

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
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
    ],
  );
}
