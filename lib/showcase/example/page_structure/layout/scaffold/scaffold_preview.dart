import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class ScaffoldPreview extends StatelessWidget {
  const ScaffoldPreview({super.key});

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppComponentTokens.pageBackgroundPreviewHeight + 100,
    child: SfScaffold(
      floatingActionButton: SfFloatingActionButton(
        icon: const Icon(RemixIcons.add_line),
        label: '新建',
        tooltip: '新建记录',
        onPressed: () {},
      ),
      bottomNavigationBar: AppBottomNavigationBar<String>(
        style: AppChromeStyle.classic,
        destinations: const [
          AppBottomNavigationDestination(
            value: 'home',
            label: '首页',
            icon: RemixIcons.home_5_line,
            selectedIcon: RemixIcons.home_5_fill,
          ),
          AppBottomNavigationDestination(
            value: 'reports',
            label: '报表',
            icon: RemixIcons.pie_chart_line,
            selectedIcon: RemixIcons.pie_chart_fill,
          ),
          AppBottomNavigationDestination(
            value: 'mine',
            label: '我的',
            icon: RemixIcons.user_3_line,
            selectedIcon: RemixIcons.user_3_fill,
          ),
        ],
        selected: 'home',
        showLabels: true,
      ),
      body: Column(
        children: [
          const AppPageHeader(title: '示例页面', showBackButton: false),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.space16),
              child: Column(
                children: [
                  AppSurface(
                    child: Row(
                      children: [
                        Container(
                          width: AppSpacing.space40,
                          height: AppSpacing.space40,
                          decoration: BoxDecoration(
                            color: Theme.of(
                              context,
                            ).colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.account_balance_wallet_outlined,
                            color: Theme.of(
                              context,
                            ).colorScheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: AppSpacing.space40,
                                height: AppSpacing.space8,
                                color: Theme.of(context).colorScheme.onSurface,
                              ),
                              const SizedBox(height: AppSpacing.space8),
                              Container(
                                width: AppSpacing.space32,
                                height: AppSpacing.space4,
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
