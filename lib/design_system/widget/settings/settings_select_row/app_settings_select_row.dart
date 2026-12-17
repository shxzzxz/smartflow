import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/menu/select_menu/app_select.dart';
import 'package:smartflow/design_system/widget/settings/settings_row/app_settings_row.dart';

class AppSettingsSelectRow<T> extends StatelessWidget {
  const AppSettingsSelectRow({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
    super.key,
    this.description,
    this.tooltip,
  });

  final String label;
  final String? description;
  final T value;
  final List<AppSelectOption<T>> options;
  final ValueChanged<T> onChanged;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return AppSelectMenu<T>(
      value: value,
      options: options,
      onChanged: onChanged,
      tooltip: tooltip ?? '选择$label',
      alignment: AppSelectMenuAlignment.end,
      triggerBuilder: (context, selected) => AppSettingsRow(
        label: label,
        description: description,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(selected.label, style: context.appTextStyles.listSupporting),
            const SizedBox(width: AppSpacing.space4),
            Icon(
              RemixIcons.arrow_right_s_line,
              size: AppSpacing.space20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}
