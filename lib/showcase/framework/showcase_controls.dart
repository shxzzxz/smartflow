import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/design_system/widget/settings/app_settings_row.dart';

/// 预览参数复用设置行，属性名用于对应生产组件的公开契约。
class ShowcaseChoice<T> extends StatelessWidget {
  const ShowcaseChoice({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    this.property,
    this.controlKey,
    super.key,
  });

  final String label;
  final String? property;
  final T value;
  final Map<T, String> options;
  final ValueChanged<T> onChanged;
  final Key? controlKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space8),
    child: AppSettingsSelectRow<T>(
      key: controlKey,
      label: label,
      description: property,
      value: value,
      options: [
        for (final entry in options.entries)
          AppSelectOption(value: entry.key, label: entry.value),
      ],
      onChanged: onChanged,
    ),
  );
}

class ShowcaseToggle extends StatelessWidget {
  const ShowcaseToggle({
    required this.label,
    required this.value,
    required this.onChanged,
    this.property,
    super.key,
  });

  final String label;
  final String? property;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space8),
    child: AppSettingsSwitchRow(
      label: label,
      description: property,
      value: value,
      onChanged: onChanged,
    ),
  );
}

class ShowcaseSlider extends StatelessWidget {
  const ShowcaseSlider({
    required this.label,
    required this.property,
    required this.value,
    required this.max,
    required this.onChanged,
    this.unit = 'dp',
    this.controlKey,
    super.key,
  });

  final String label;
  final String property;
  final double value;
  final double max;
  final String unit;
  final ValueChanged<double> onChanged;
  final Key? controlKey;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.space8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSettingsRow(
          label: label,
          description: property,
          child: Text(
            '${value.round()} $unit',
            style: context.appTextStyles.listSupporting,
          ),
        ),
        Slider(
          key: controlKey,
          value: value,
          max: max,
          label: '${value.round()} $unit',
          onChanged: (value) => onChanged(value.roundToDouble()),
        ),
      ],
    ),
  );
}
