import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/app_inline_action_button.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class InlineActionButtonPreview extends StatelessWidget {
  const InlineActionButtonPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space8,
      children: [
        SizedBox(
          width: 132,
          child: AppInlineActionButton(
            icon: RemixIcons.refresh_line,
            label: '刷新',
            onPressed: () => showcaseMessage(context, '行内操作已触发'),
          ),
        ),
        SizedBox(
          width: 132,
          child: AppInlineActionButton(
            icon: RemixIcons.more_2_line,
            label: '更多操作',
            onPressed: () => showcaseMessage(context, '更多操作已触发'),
          ),
        ),
      ],
    );
  }
}
