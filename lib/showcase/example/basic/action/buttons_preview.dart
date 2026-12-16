import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class ButtonsPreview extends StatelessWidget {
  const ButtonsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        FilledButton(
          onPressed: () => showcaseMessage(context, '主要操作'),
          child: const Text('主要按钮'),
        ),
        OutlinedButton(
          onPressed: () => showcaseMessage(context, '次要操作'),
          child: const Text('次要按钮'),
        ),
        TextButton(
          onPressed: () => showcaseMessage(context, '文本操作'),
          child: const Text('文本按钮'),
        ),
        const FilledButton(onPressed: null, child: Text('禁用按钮')),
        IconButton(
          tooltip: '刷新',
          onPressed: () => showcaseMessage(context, '已刷新'),
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}
