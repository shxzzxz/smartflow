import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class PageBackgroundPreview extends StatelessWidget {
  const PageBackgroundPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppComponentTokens.pageBackgroundPreviewHeight,
      child: const AppScaffold(
        body: Center(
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
