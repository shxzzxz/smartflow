import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class SwitchRowPreview extends StatefulWidget {
  const SwitchRowPreview({super.key});
  @override
  State<SwitchRowPreview> createState() => _SwitchRowPreviewState();
}

class _SwitchRowPreviewState extends State<SwitchRowPreview> {
  var _switchValue = true;
  var _describedSwitchValue = false;

  @override
  Widget build(BuildContext context) => _switchRowPreview();

  Widget _switchRowPreview() {
    return AppPlainFormSection(
      children: [
        AppPlainSwitchRow(
          label: _switchValue ? '开启状态' : '关闭状态',
          value: _switchValue,
          onChanged: (value) => setState(() => _switchValue = value),
        ),
        AppPlainSwitchRow(
          label: '带描述状态',
          description: '描述文案补充说明开关的影响范围',
          value: _describedSwitchValue,
          onChanged: (value) => setState(() => _describedSwitchValue = value),
        ),
        const AppPlainSwitchRow(
          label: '禁用状态',
          value: true,
          enabled: false,
          onChanged: ignoreShowcaseSwitchChange,
        ),
      ],
    );
  }
}
