import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class FrostedSurfacePreview extends StatelessWidget {
  const FrostedSurfacePreview({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space12,
    children: [
      for (final variant in AppFrostedSurfaceVariant.values)
        ShowcaseState(
          label: variant == AppFrostedSurfaceVariant.floating ? '悬浮玻璃' : '背景玻璃',
          child: PreviewBackdrop(
            child: AppFrostedSurface(
              variant: variant,
              borderRadius: AppSpacing.space16,
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.space16),
                child: Text('文字、边缘和阴影跟随亮暗主题'),
              ),
            ),
          ),
        ),
    ],
  );
}
