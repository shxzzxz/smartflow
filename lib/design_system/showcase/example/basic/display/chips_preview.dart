import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class ChipsPreview extends StatelessWidget {
  const ChipsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final financeColors = Theme.of(context).extension<AppThemeExtension>()!;
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        const Chip(label: Text('默认标签')),
        Chip(
          avatar: Icon(Icons.check_rounded, color: financeColors.success),
          label: const Text('成功标签'),
          backgroundColor: financeColors.success.withValues(alpha: 0.1),
          side: BorderSide.none,
        ),
        Chip(
          avatar: Icon(
            Icons.warning_amber_rounded,
            color: financeColors.warning,
          ),
          label: const Text('警告标签'),
          backgroundColor: financeColors.warning.withValues(alpha: 0.1),
          side: BorderSide.none,
        ),
        Chip(
          avatar: Icon(Icons.info_rounded, color: financeColors.info),
          label: const Text('信息标签'),
          backgroundColor: financeColors.info.withValues(alpha: 0.1),
          side: BorderSide.none,
        ),
        Chip(
          avatar: Icon(Icons.cancel_rounded, color: financeColors.danger),
          label: const Text('危险标签'),
          backgroundColor: financeColors.danger.withValues(alpha: 0.1),
          side: BorderSide.none,
        ),
      ],
    );
  }
}
