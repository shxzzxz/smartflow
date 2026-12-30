import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'list_item/list_item_preview.dart';
import 'list_section/list_section_playground.dart';
import 'list_section/list_section_preview.dart';
import 'section_header/section_header_preview.dart';
import 'swipe_action/swipe_action_preview.dart';

final listsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'listItem',
    category: '列表与分组',
    title: '列表项',
    componentNames: 'SfListItem',
    keywords: ['设置项', '设置行', '开关', '选择', '导航'],
    description: '',
    playgroundBuilder: (_) => const ListItemPlayground(),
    previewBuilder: (_) => const ListItemPreview(),
    previewOnPage: true,
    previewHasHeadings: true,
  ),
  ShowcaseExample(
    id: 'listSection',
    category: '列表与分组',
    title: '列表分组',
    componentNames: 'SfListSection / SfListDivider',
    keywords: ['分组列表', '分隔线', '折叠', '材质'],
    description: '',
    playgroundBuilder: (_) => const ListSectionPlayground(),
    previewBuilder: (_) => const ListSectionPreview(),
    previewOnPage: true,
    previewHasHeadings: true,
  ),
  ShowcaseExample(
    id: 'sectionHeader',
    category: '列表与分组',
    title: '分组标题',
    componentNames: 'SfSectionHeader',
    keywords: ['标题', '说明', '右侧操作'],
    description: '',
    playgroundBuilder: (_) => const SectionHeaderPlayground(),
    previewBuilder: (_) => const SectionHeaderPreview(),
    previewOnPage: true,
    previewHasHeadings: true,
  ),
  ShowcaseExample(
    id: 'swipeAction',
    category: '列表与分组',
    title: '滑动操作',
    componentNames: 'SfSwipeAction / SfSwipeActionItem',
    keywords: ['侧滑', '快捷操作', '回弹'],
    description: '',
    playgroundBuilder: (_) => const SwipeActionPlayground(),
    previewBuilder: (_) => const SwipeActionPreview(),
    previewOnPage: true,
    previewHasHeadings: true,
  ),
];
