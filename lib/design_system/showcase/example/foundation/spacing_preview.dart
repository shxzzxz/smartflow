import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class SpacingPreview extends StatelessWidget {
  const SpacingPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: AppSpacing.space12,
      runSpacing: AppSpacing.space12,
      children: [
        TokenSample(
          label: 'space8',
          size: AppSpacing.space8,
          radius: AppRadius.radiusMd,
        ),
        TokenSample(
          label: 'space16',
          size: AppSpacing.space16,
          radius: AppRadius.radiusMd,
        ),
        TokenSample(
          label: 'space24',
          size: AppSpacing.space24,
          radius: AppRadius.radiusMd,
        ),
      ],
    );
  }
}
