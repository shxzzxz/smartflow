import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

class SurfacePreview extends StatelessWidget {
  const SurfacePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        for (final variant in AppSurfaceVariant.values)
          ShowcaseState(
            label: variant == AppSurfaceVariant.filled ? '柔和填充与阴影' : '细描边，无阴影',
            child: AppSurface(
              variant: variant,
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.space16),
                child: Text('通用表面承载调用方内容'),
              ),
            ),
          ),
        ShowcaseState(
          label: '可点击入口，轻微缩放',
          child: AppSurface(
            onTap: () => showcaseMessage(context, '已打开示例入口'),
            pressFeedback: AppSurfacePressFeedback.scale,
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.space16),
              child: Text('按住查看反馈，松开执行操作'),
            ),
          ),
        ),
        AppSurface(
          enabled: false,
          onTap: () => showcaseMessage(context, '此操作已禁用'),
          child: const Padding(
            padding: EdgeInsets.all(AppSpacing.space16),
            child: Text('禁用操作，内容保持可读'),
          ),
        ),
      ],
    );
  }
}
