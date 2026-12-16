import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'bottom_navigation_preview.dart';
import 'package:smartflow/showcase/example/basic/navigation/page_header_preview.dart';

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
    componentNames:
        'AppPageHeader / AppHeaderIconButton / AppHeaderTextButton / AppHeaderTabs / AppTabSwipeRegion / '
        'AppHeaderControlSurface / AppHeaderAppearanceScope',
    keywords: ['布局', '标题', '页头', '返回', '操作', '月份', '账本', '毛玻璃', '悬浮', 'Tab'],
    description: '布局、标题、页头的呈现与交互。',
    previewBuilder: (_) => const PageHeaderPreviews(),
    previewOnPage: true,
  ),
];
