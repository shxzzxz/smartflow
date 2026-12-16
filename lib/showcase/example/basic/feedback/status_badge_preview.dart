import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';

class StatusBadgePreview extends StatelessWidget {
  const StatusBadgePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: const [
        AppStatusBadge(
          presentation: AppStatusBadgePresentation(
            label: '已完成',
            tone: AppStatusTone.success,
          ),
        ),
        AppStatusBadge(
          presentation: AppStatusBadgePresentation(
            label: '待处理',
            tone: AppStatusTone.warning,
          ),
        ),
        AppStatusBadge(
          presentation: AppStatusBadgePresentation(
            label: '已逾期',
            tone: AppStatusTone.danger,
          ),
        ),
        AppStatusBadge(
          presentation: AppStatusBadgePresentation(
            label: '紧凑状态',
            tone: AppStatusTone.neutral,
          ),
          size: AppStatusBadgeSize.compact,
        ),
      ],
    );
  }
}
