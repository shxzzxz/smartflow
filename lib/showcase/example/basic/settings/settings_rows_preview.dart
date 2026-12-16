import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/list.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/design_system/widget/settings/app_settings_row.dart';

class SettingsRowsPreview extends StatefulWidget {
  const SettingsRowsPreview({super.key});
  @override
  State<SettingsRowsPreview> createState() => _SettingsRowsPreviewState();
}

class _SettingsRowsPreviewState extends State<SettingsRowsPreview> {
  var _settingsSelectValue = 0;
  var _switchValue = true;

  @override
  Widget build(BuildContext context) => _settingsRowsPreview();

  Widget _settingsRowsPreview() {
    return Column(
      children: [
        AppSettingsSwitchRow(
          label: '显示余额',
          description: '在账户列表中显示余额',
          value: _switchValue,
          onChanged: (value) => setState(() => _switchValue = value),
        ),
        const Divider(height: AppListTokens.dividerThickness),
        AppSettingsSelectRow<int>(
          label: '下拉灵敏度',
          description: '选择下拉触发所需的距离',
          value: _settingsSelectValue,
          options: const [
            AppSelectOption(value: 0, label: '灵敏'),
            AppSelectOption(value: 1, label: '稳妥'),
          ],
          onChanged: (value) => setState(() => _settingsSelectValue = value),
        ),
      ],
    );
  }
}
