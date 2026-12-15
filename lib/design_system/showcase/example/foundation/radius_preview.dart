import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class RadiusPreview extends StatelessWidget {
  const RadiusPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: AppSpacing.space12,
      runSpacing: AppSpacing.space12,
      children: [
        TokenSample(
          label: 'radiusSm',
          size: AppSpacing.space8,
          radius: AppRadius.radiusSm,
        ),
        TokenSample(
          label: 'radiusMd',
          size: AppSpacing.space8,
          radius: AppRadius.radiusMd,
        ),
        TokenSample(
          label: 'radiusLg',
          size: AppSpacing.space8,
          radius: AppRadius.radiusLg,
        ),
      ],
    );
  }
}
