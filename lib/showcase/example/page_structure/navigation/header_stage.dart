import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

Widget headerExample(BuildContext context, String label, Widget header) =>
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(
            left: AppSpacing.space16,
            bottom: AppSpacing.space8,
          ),
          child: Text(label, style: context.appTextStyles.listSupporting),
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.radiusXl),
          child: AppPageBackground(
            child: AppPageHeaderBackgroundScope(
              topInset: AppSpacing.space24,
              child: Padding(
                padding: const EdgeInsets.only(
                  top: AppSpacing.space24,
                  bottom: AppSpacing.space12,
                ),
                child: header,
              ),
            ),
          ),
        ),
      ],
    );

AppPopupMenuButton headerMenu(BuildContext context) => AppPopupMenuButton(
  tooltip: '更多操作',
  icon: RemixIcons.more_2_line,
  items: [
    AppPopupMenuAction(
      label: '页面设置',
      icon: RemixIcons.settings_3_line,
      onPressed: () => showcaseMessage(context, '页面设置'),
    ),
  ],
);
