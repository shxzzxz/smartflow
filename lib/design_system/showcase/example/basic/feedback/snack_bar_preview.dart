import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class SnackBarPreview extends StatelessWidget {
  const SnackBarPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        FilledButton.icon(
          onPressed: () => showcaseMessage(context, '操作成功'),
          icon: const Icon(Icons.check_circle_outline_rounded),
          label: const Text('显示成功提示'),
        ),
        OutlinedButton.icon(
          onPressed: () => showcaseMessage(context, '操作失败，请稍后重试'),
          icon: const Icon(Icons.error_outline_rounded),
          label: const Text('显示错误提示'),
        ),
      ],
    );
  }
}
