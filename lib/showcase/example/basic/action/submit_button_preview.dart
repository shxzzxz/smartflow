import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/app_action_tone.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class SubmitButtonPreview extends StatelessWidget {
  const SubmitButtonPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        ShowcaseState(
          label: '默认状态',
          child: AppSubmitButton(
            label: '主要按钮',
            onPressed: () => showcaseMessage(context, '已触发主要按钮'),
          ),
        ),
        ShowcaseState(
          label: '危险操作',
          child: AppSubmitButton(
            label: '危险按钮',
            tone: AppActionTone.danger,
            onPressed: () => showcaseMessage(context, '已触发危险按钮'),
          ),
        ),
        const ShowcaseState(
          label: '加载状态',
          child: AppSubmitButton(label: '加载按钮', loading: true, onPressed: null),
        ),
        const ShowcaseState(
          label: '禁用状态',
          child: AppSubmitButton(label: '禁用按钮', onPressed: null),
        ),
      ],
    );
  }
}
