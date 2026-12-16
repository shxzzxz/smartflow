import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/category/category_avatar.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon_bubble.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/showcase/framework/showcase_preview.dart';

class BusinessIconsPreview extends StatelessWidget {
  const BusinessIconsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space12,
      children: [
        ShowcaseState(
          inline: true,
          label: '业务图标（SVG 风格资源）',
          child: Wrap(
            spacing: AppSpacing.space12,
            children: [
              BusinessIcon(
                iconRef: 'builtin:category:rounded-line:meal',
                size: 28,
              ),
              BusinessIcon(
                iconRef: 'builtin:category:rounded-line:metro',
                size: 28,
              ),
              BusinessIcon(
                iconRef: 'builtin:category:rounded-line:salary',
                size: 28,
              ),
              BusinessIcon(
                iconRef: 'builtin:account:brand:alipay',
                usage: BusinessIconUsage.account,
                size: 28,
              ),
            ],
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '图标气泡',
          child: Wrap(
            spacing: AppSpacing.space16,
            children: [
              BusinessIconBubble(
                size: 40,
                label: '未选中',
                child: BusinessIcon(
                  iconRef: 'builtin:category:rounded-line:meal',
                  size: 24,
                ),
              ),
              BusinessIconBubble(
                size: 40,
                selected: true,
                label: '选中',
                child: BusinessIcon(
                  iconRef: 'builtin:category:rounded-line:meal',
                  size: 24,
                ),
              ),
            ],
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '分类头像',
          child: Wrap(
            spacing: AppSpacing.space16,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              CategoryAvatar(iconKey: 'meal'),
              CategoryAvatar(iconKey: 'shopping', size: 40),
            ],
          ),
        ),
      ],
    );
  }
}
