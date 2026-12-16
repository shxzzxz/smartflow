import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/app_action_tone.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

class SwipeActionPreview extends StatefulWidget {
  const SwipeActionPreview({super.key});

  @override
  State<SwipeActionPreview> createState() => _SwipeActionPreviewState();
}

class _SwipeActionPreviewState extends State<SwipeActionPreview> {
  String? _result;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpacing.space12,
      children: [
        for (final dual in [false, true])
          AppSwipeAction(
            primaryAction: AppSwipeActionItem(
              label: '编辑',
              icon: Icons.edit_rounded,
              onTriggered: () =>
                  setState(() => _result = dual ? '双操作已触发编辑' : '单操作已触发编辑'),
            ),
            secondaryAction: dual
                ? AppSwipeActionItem(
                    label: '删除',
                    icon: Icons.delete_outline_rounded,
                    tone: AppActionTone.danger,
                    onTriggered: () => setState(() => _result = '双操作已触发删除'),
                  )
                : null,
            child: AppSurface(
              variant: AppSurfaceVariant.outlined,
              child: ListTile(
                leading: const Icon(Icons.swipe_right_rounded),
                title: Text(dual ? '双操作' : '单操作'),
                subtitle: Text(dual ? '右滑 25% 编辑，55% 删除' : '右滑 40% 编辑'),
              ),
            ),
          ),
        if (_result case final result?) Text(result),
      ],
    );
  }
}
