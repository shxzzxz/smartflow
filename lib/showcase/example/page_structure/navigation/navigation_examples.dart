import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'bottom_navigation_bar/bottom_navigation_bar_preview.dart';
import 'header_select_button/header_select_button_preview.dart';
import 'header_tabs/header_tabs_preview.dart';
import 'month_selector/month_selector_preview.dart';
import 'page_header/page_header_preview.dart';
import 'tab_swipe_region/tab_swipe_region_preview.dart';

final navigationExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'bottomNavigation',
    category: '页面导航',
    title: '底部导航栏',
    componentNames: 'AppBottomNavigationBar',
    keywords: ['导航', '底部', '目的地', '切换'],
    description: '点击三个模拟目的地，查看底部导航的选中状态。',
    previewBuilder: (_) => const BottomNavigationPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'pageHeader',
    category: '页面导航',
    title: '页面头部',
    componentNames: 'AppPageHeader / AppHeaderIconButton / AppHeaderTextButton',
    keywords: ['布局', '标题', '页头', '返回', '操作', '账本', '毛玻璃'],
    description: '布局、标题、页头的呈现与交互。',
    previewBuilder: (_) => const PageHeaderPreviews(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'headerTabs',
    category: '页面导航',
    title: '页头页签',
    componentNames: 'AppHeaderTabs',
    keywords: ['页签', 'Tab'],
    description: '居中页签。',
    previewBuilder: (_) => const HeaderTabsPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'headerSelectButton',
    category: '页面导航',
    title: '页头选择按钮',
    componentNames: 'AppHeaderSelectButton',
    keywords: ['菜单', '模式', '单选'],
    description: '名称选择与工作流回调。',
    previewBuilder: (_) => const HeaderSelectButtonPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'monthSelector',
    category: '页面导航',
    title: '月份导航',
    componentNames: 'AppMonthSelector',
    keywords: ['月份', '上个月', '下个月'],
    description: '三段同行与紧凑月份选择。',
    previewBuilder: (_) => const MonthSelectorPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'tabSwipeRegion',
    category: '页面导航',
    title: '页签滑动区域',
    componentNames: 'AppTabSwipeRegion',
    keywords: ['滑动', '切换', 'Tab'],
    description: '中间悬浮 Tab。',
    previewBuilder: (_) => const TabSwipeRegionPreview(),
    previewOnPage: true,
  ),
];
