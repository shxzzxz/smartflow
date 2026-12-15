import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class StatusFeedbackPreview extends StatelessWidget {
  const StatusFeedbackPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space8,
      children: [
        const AppStatusBanner(
          message: '操作成功的提示文案',
          tone: AppStatusTone.success,
        ),
        const AppStatusBanner(
          message: '需要注意的提示文案',
          tone: AppStatusTone.warning,
        ),
        const AppStatusBanner(message: '操作失败的提示文案', tone: AppStatusTone.danger),
        AppStatusBanner(
          message: '普通提示的文案内容',
          tone: AppStatusTone.info,
          action: TextButton(
            onPressed: () => showcaseMessage(context, '已确认'),
            child: const Text('确认'),
          ),
        ),
      ],
    );
  }
}
