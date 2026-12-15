import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/feedback/empty_state_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/feedback/progress_indicators_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/feedback/snack_bar_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/feedback/status_badge_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/feedback/status_feedback_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/feedback/status_playground.dart';

final feedbackExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'emptyState',
    category: '反馈与状态',
    title: '空状态面板',
    componentNames: 'AppEmptyState',
    keywords: ['空状态', '无数据', '搜索', '操作', '布局'],
    description: '空状态、无数据、搜索的呈现与交互。',
    previewBuilder: (_) => const EmptyStatePreview(),
  ),
  ShowcaseExample(
    id: 'progressIndicators',
    category: '反馈与状态',
    title: '进度条',
    componentNames: 'LinearProgressIndicator',
    keywords: ['进度', '百分比', '状态'],
    description: '进度、百分比、状态的呈现与交互。',
    previewBuilder: (_) => const ProgressIndicatorsPreview(),
  ),
  ShowcaseExample(
    id: 'statusBadge',
    category: '反馈与状态',
    title: '状态标签',
    componentNames: 'AppStatusBadge',
    keywords: ['状态', '标签', '详情', '列表', '紧凑'],
    description: '以统一语义和尺寸呈现简短状态。',
    previewBuilder: (_) => const StatusBadgePreview(),
    playgroundBuilder: (_) => const StatusPlayground(kind: 'statusBadge'),
  ),
  ShowcaseExample(
    id: 'statusFeedback',
    category: '反馈与状态',
    title: '状态提示',
    componentNames: 'AppStatusBanner',
    keywords: ['成功', '注意', '失败', '信息', '提示'],
    description: '结合图标、文字和可选操作传达状态。',
    previewBuilder: (_) => const StatusFeedbackPreview(),
    playgroundBuilder: (_) => const StatusPlayground(kind: 'statusFeedback'),
  ),
  ShowcaseExample(
    id: 'snackBar',
    category: '反馈与状态',
    title: '消息提示',
    componentNames: 'SnackBar',
    keywords: ['成功', '失败', '消息', '提示'],
    description: '成功、失败、消息的呈现与交互。',
    previewBuilder: (_) => const SnackBarPreview(),
  ),
];
