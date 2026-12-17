import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'list_divider/list_divider_preview.dart';
import 'list_section/list_section_playground.dart';
import 'list_section/list_section_preview.dart';
import 'section_header/section_header_preview.dart';
import 'swipe_action/swipe_action_preview.dart';

final listsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'swipeAction',
    category: '列表与分组',
    title: '滑动操作',
    componentNames: 'AppSwipeAction / AppSwipeActionItem',
    keywords: ['滑动', '快捷操作'],
    description: '向右滑动，比较单操作和双操作的触发距离，回拖可切换或取消。',
    previewBuilder: (_) => const SwipeActionPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'listDivider',
    category: '列表与分组',
    title: '列表分隔线',
    componentNames: 'AppListDivider',
    keywords: ['列表', '分隔线', '内缩'],
    description: '列表、分隔线、内缩的呈现与交互。',
    previewBuilder: (_) => const ListDividerPreview(),
  ),
  ShowcaseExample(
    id: 'listSection',
    category: '列表与分组',
    title: '分组列表',
    componentNames: 'AppListSection',
    keywords: ['布局', '列表', '分组', '分割线', '标题'],
    description: '组合分组标题、列表表面和统一分隔线。',
    previewBuilder: (_) => const ListSectionPreview(),
    playgroundBuilder: (_) => const ListPlayground(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'sectionHeader',
    category: '列表与分组',
    title: '分组标题',
    componentNames: 'AppSectionHeader',
    keywords: ['标题', '说明'],
    description: '组合标题、说明和右侧操作。',
    previewBuilder: (_) => const SectionHeaderPreview(),
  ),
];
