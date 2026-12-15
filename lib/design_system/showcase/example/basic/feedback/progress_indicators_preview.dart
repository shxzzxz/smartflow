import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class ProgressIndicatorsPreview extends StatelessWidget {
  const ProgressIndicatorsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<AppThemeExtension>()!;
    return Column(
      spacing: AppSpacing.space16,
      children: [
        ProgressSample(label: '默认 60%', value: 0.6, color: colors.primary),
        ProgressSample(
          label: '成功 30%',
          value: 0.3,
          color: financeColors.success,
        ),
        ProgressSample(
          label: '警告 80%',
          value: 0.8,
          color: financeColors.warning,
        ),
        ProgressSample(
          label: '危险 50%',
          value: 0.5,
          color: financeColors.danger,
        ),
      ],
    );
  }
}
