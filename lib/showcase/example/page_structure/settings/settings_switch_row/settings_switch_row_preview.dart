import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class SettingsSwitchRowPreview extends StatefulWidget {
  const SettingsSwitchRowPreview({super.key});

  @override
  State<SettingsSwitchRowPreview> createState() =>
      _SettingsSwitchRowPreviewState();
}

class _SettingsSwitchRowPreviewState extends State<SettingsSwitchRowPreview> {
  var _switchValue = true;

  @override
  Widget build(BuildContext context) => AppSettingsSwitchRow(
    label: '显示余额',
    description: '在账户列表中显示余额',
    value: _switchValue,
    onChanged: (value) => setState(() => _switchValue = value),
  );
}
