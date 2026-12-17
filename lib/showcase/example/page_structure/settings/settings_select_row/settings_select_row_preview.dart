import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class SettingsSelectRowPreview extends StatefulWidget {
  const SettingsSelectRowPreview({super.key});

  @override
  State<SettingsSelectRowPreview> createState() =>
      _SettingsSelectRowPreviewState();
}

class _SettingsSelectRowPreviewState extends State<SettingsSelectRowPreview> {
  var _settingsSelectValue = 0;

  @override
  Widget build(BuildContext context) => AppSettingsSelectRow<int>(
    label: '下拉灵敏度',
    description: '选择下拉触发所需的距离',
    value: _settingsSelectValue,
    options: const [
      AppSelectOption(value: 0, label: '灵敏'),
      AppSelectOption(value: 1, label: '稳妥'),
    ],
    onChanged: (value) => setState(() => _settingsSelectValue = value),
  );
}
