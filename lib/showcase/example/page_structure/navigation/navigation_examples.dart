import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'bottom_navigation_bar/bottom_navigation_bar_preview.dart';
import 'period_navigator/period_navigator_preview.dart';
import 'top_app_bar/top_app_bar_preview.dart';
import 'tab_bar/tab_bar_preview.dart';

final navigationExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'topAppBar',
    category: '页面导航',
    title: '顶部导航栏',
    componentNames: 'SfTopAppBar',
    keywords: ['页头', '标题', '返回', '操作', '账本', '材质'],
    description: '',
    playgroundBuilder: (_) => const TopAppBarPlayground(),
    previewBuilder: (_) => const TopAppBarPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'bottomNavigation',
    category: '页面导航',
    title: '底部导航栏',
    componentNames: 'SfBottomNavigationBar / SfNavigationDestination',
    keywords: ['导航', '目的地', '切换', '固定', '悬浮', '材质'],
    description: '',
    playgroundBuilder: (_) => const BottomNavigationPlayground(),
    previewBuilder: (_) => const BottomNavigationPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'tabBar',
    category: '页面导航',
    title: '页签栏',
    componentNames: 'SfTabBar / SfTabSwipeRegion',
    keywords: ['页签', '内容切换', '滑动', '指示器'],
    description: '',
    playgroundBuilder: (_) => const TabBarPlayground(),
    previewBuilder: (_) => const TabBarPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'periodNavigator',
    category: '页面导航',
    title: '周期导航',
    componentNames: 'SfPeriodNavigator',
    keywords: ['周期', '月份', '日期', '上一期', '下一期'],
    description: '',
    playgroundBuilder: (_) => const PeriodNavigatorPlayground(),
    previewBuilder: (_) => const PeriodNavigatorPreview(),
    previewHasHeadings: true,
    previewOnPage: true,
  ),
];
