import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/selection/switch/sf_switch.dart';
import 'package:smartflow/design_system/widget/settings/settings_row/app_settings_row.dart';

class AppSettingsSwitchRow extends StatelessWidget {
  const AppSettingsSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
    this.description,
    this.enabled = true,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && onChanged != null;
    return SwitchRowInteraction(
      value: value,
      onChanged: interactive ? onChanged : null,
      builder: (control, states, onTap) => AppSettingsRow(
        statesController: states,
        label: label,
        description: description,
        enabled: interactive,
        onTap: onTap,
        child: control,
      ),
    );
  }
}
