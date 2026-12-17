import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class PageBackgroundPreview extends StatelessWidget {
  const PageBackgroundPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppComponentTokens.pageBackgroundPreviewHeight,
      child: const AppPageBackground(
        child: Center(
          child: AppSurface(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.space16),
              child: Text('内容表面'),
            ),
          ),
        ),
      ),
    );
  }
}
