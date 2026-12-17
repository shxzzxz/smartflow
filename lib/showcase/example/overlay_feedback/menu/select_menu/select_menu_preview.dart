import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class SelectMenuPreview extends StatefulWidget {
  const SelectMenuPreview({super.key});
  @override
  State<SelectMenuPreview> createState() => _SelectMenuPreviewState();
}

class _SelectMenuPreviewState extends State<SelectMenuPreview> {
  var _settingsSelectValue = 0;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AppSelectMenu<int>(
          options: const [
            AppSelectOption(value: 0, label: '按月', icon: Icons.calendar_month),
            AppSelectOption(value: 1, label: '按年', icon: Icons.date_range),
          ],
          value: _settingsSelectValue,
          tooltip: '选择周期',
          onChanged: (value) => setState(() => _settingsSelectValue = value),
          triggerBuilder: (context, selected) => DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: Theme.of(context).colorScheme.outline),
              borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space12,
                vertical: AppSpacing.space8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected.icon != null) ...[
                    Icon(selected.icon, size: AppSpacing.space20),
                    const SizedBox(width: AppSpacing.space6),
                  ],
                  Text(selected.label),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space12),
        Text('当前：${_settingsSelectValue == 0 ? '按月' : '按年'}'),
      ],
    );
  }
}
