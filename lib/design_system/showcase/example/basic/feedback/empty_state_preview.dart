import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

class EmptyStatePreview extends StatelessWidget {
  const EmptyStatePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSurface(
          variant: AppSurfaceVariant.outlined,
          child: AppEmptyState(
            icon: const Icon(RemixIcons.search_eye_line),
            title: '没有找到相关内容',
            message: '可以换一个关键词试试。',
            action: FilledButton.icon(
              onPressed: () {},
              icon: const Icon(RemixIcons.refresh_line),
              label: const Text('重新搜索'),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space12),
        const AppSurface(
          child: AppEmptyState(
            layout: AppEmptyStateLayout.inline,
            icon: Icon(RemixIcons.wallet_3_line),
            title: '还没有账户，点击右上角"+"新建',
          ),
        ),
      ],
    );
  }
}
