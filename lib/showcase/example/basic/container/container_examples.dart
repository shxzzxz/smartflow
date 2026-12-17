import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'swipe_action_preview.dart';

final containerExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'swipeAction',
    category: '布局与容器',
    title: '滑动操作',
    componentNames: 'AppSwipeAction / AppSwipeActionItem',
    keywords: ['滑动', '快捷操作'],
    description: '向右滑动，比较单操作和双操作的触发距离，回拖可切换或取消。',
    previewBuilder: (_) => const SwipeActionPreview(),
    previewOnPage: true,
  ),
];
