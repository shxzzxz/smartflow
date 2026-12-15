import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/action/button_playground.dart';
import 'package:smartflow/design_system/showcase/example/basic/action/buttons_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/action/inline_action_button_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/action/submit_button_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/action/swipe_action_preview.dart';

final actionsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'buttons',
    category: '按钮与操作',
    title: '按钮',
    componentNames: 'FilledButton / OutlinedButton / TextButton',
    keywords: ['按钮', '主要', '次要', '禁用'],
    description: '区分主要、次要和文本操作，展示禁用反馈。',
    previewBuilder: (_) => const ButtonsPreview(),
    playgroundBuilder: (_) => const ButtonPlayground(kind: 'buttons'),
  ),
  ShowcaseExample(
    id: 'inlineActionButton',
    category: '按钮与操作',
    title: '行内操作按钮',
    componentNames: 'AppInlineActionButton',
    keywords: ['按钮', '行内', '图标', '详情', '紧凑'],
    description: '在紧凑操作区组合图标与文字。',
    previewBuilder: (_) => const InlineActionButtonPreview(),
    playgroundBuilder: (_) =>
        const ButtonPlayground(kind: 'inlineActionButton'),
  ),
  ShowcaseExample(
    id: 'submitButton',
    category: '按钮与操作',
    title: '提交按钮',
    componentNames: 'AppSubmitButton',
    keywords: ['按钮', '提交', '加载', '禁用'],
    description: '展示提交、危险操作、加载和禁用状态。',
    previewBuilder: (_) => const SubmitButtonPreview(),
    playgroundBuilder: (_) => const ButtonPlayground(kind: 'submitButton'),
  ),
  ShowcaseExample(
    id: 'swipeAction',
    category: '按钮与操作',
    title: '滑动操作',
    componentNames: 'AppSwipeAction',
    keywords: ['滑动', '快捷操作'],
    description: '滑动、快捷操作的呈现与交互。',
    previewBuilder: (_) => const SwipeActionPreview(),
  ),
];
