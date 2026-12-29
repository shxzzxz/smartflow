import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

const navigationFinishes = {
  SfSurfaceFinish.auto: '自动',
  SfSurfaceFinish.flat: '平面',
  SfSurfaceFinish.soft: '柔光',
  SfSurfaceFinish.translucent: '半透',
  SfSurfaceFinish.frosted: '磨砂',
  SfSurfaceFinish.glass: '玻璃',
};

class NavigationStage extends StatelessWidget {
  const NavigationStage({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.radiusXl),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              colors.primaryContainer,
              colors.surface,
              colors.tertiaryContainer,
            ],
          ),
        ),
        child: SfTopAppBarBackgroundScope(
          topInset: AppSpacing.space16,
          child: Padding(
            padding: const EdgeInsets.only(
              top: AppSpacing.space16,
              bottom: AppSpacing.space12,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

Widget headerExample(BuildContext context, String label, Widget header) =>
    ShowcaseState(
      label: label,
      child: NavigationStage(child: header),
    );

SfPopupMenu headerMenu(BuildContext context) => SfPopupMenu.icon(
  tooltip: '更多操作',
  icon: const Icon(RemixIcons.more_2_line),
  items: [
    SfMenuItem.action(
      label: '页面设置',
      leading: const Icon(RemixIcons.settings_3_line),
      onPressed: () => showcaseMessage(context, '页面设置'),
    ),
  ],
);
