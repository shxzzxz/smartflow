import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import '../overlay/overlay_preview.dart';
part 'snack_bar/snack_bar_preview.dart';
part 'banner_preview.dart';
part 'progress_preview.dart';
part 'state_view_preview.dart';
part 'badge_preview.dart';

final feedbackExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'snackBar',
    category: '反馈与状态',
    title: '消息提示',
    componentNames: 'SfSnackBar',
    description: '悬浮、操作、位置与消息队列。',
    keywords: ['Toast'],
    previewBuilder: (_) => const _SnackBarExamples(),
    playgroundBuilder: (_) => const _SnackBarPlayground(),
  ),
  ShowcaseExample(
    id: 'statusFeedback',
    category: '反馈与状态',
    title: '提示条',
    componentNames: 'SfBanner',
    description: '行内提醒、重试与长文案展开。',
    keywords: ['状态提示'],
    previewBuilder: (_) => const _BannerExamples(),
    playgroundBuilder: (_) => const _BannerPlayground(),
  ),
  ShowcaseExample(
    id: 'progressIndicators',
    category: '反馈与状态',
    title: '进度指示器',
    componentNames: 'SfProgressIndicator',
    description: '线性、环形和三点加载动效。',
    keywords: ['进度条'],
    previewBuilder: (_) => const _ProgressExamples(),
    playgroundBuilder: (_) => const _ProgressPlayground(),
  ),
  ShowcaseExample(
    id: 'emptyState',
    category: '反馈与状态',
    title: '状态视图',
    componentNames: 'SfStateView',
    description: '空状态、搜索无结果、失败和加载。',
    keywords: ['空状态面板'],
    previewBuilder: (_) => const _StateViewExamples(),
    playgroundBuilder: (_) => const _StateViewPlayground(),
  ),
  ShowcaseExample(
    id: 'statusBadge',
    category: '反馈与状态',
    title: '角标',
    componentNames: 'SfBadge',
    description: '红点、未读计数与短文字。',
    keywords: ['通知'],
    previewBuilder: (_) => const _BadgeExamples(),
    playgroundBuilder: (_) => const _BadgePlayground(),
  ),
];
const _tones = {
  SfStatusTone.neutral: '中性',
  SfStatusTone.primary: '主题',
  SfStatusTone.info: '信息',
  SfStatusTone.success: '成功',
  SfStatusTone.warning: '警告',
  SfStatusTone.danger: '危险',
};
const _message = '显示内容已更新';
const _long = '最新内容暂时无法同步。当前显示的是上次保存的版本，网络恢复后可以重新加载。';

class _Panel extends StatefulWidget {
  const _Panel({
    required this.preview,
    required this.controls,
    this.appearance = const [],
    this.behavior = const [],
  });
  final Widget preview;
  final List<Widget> controls, appearance, behavior;
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final tabs = {
      '常用': widget.controls,
      if (widget.appearance.isNotEmpty) '外观': widget.appearance,
      if (widget.behavior.isNotEmpty) '交互': widget.behavior,
    };
    return ShowcasePlayground(
      preview: widget.preview,
      controlTabs: tabs.length == 1
          ? null
          : Padding(
              padding: const EdgeInsets.all(12),
              child: SfSegmentedButton<int>(
                layout: SfSegmentLayout.expanded,
                segments: [
                  for (final (i, label) in tabs.keys.indexed)
                    SfSegment(value: i, label: label),
                ],
                selected: index,
                onChanged: (i) => setState(() => index = i),
              ),
            ),
      controls: tabs.values.elementAt(index),
    );
  }
}

Widget _toggle(
  String label,
  String property,
  bool value,
  ValueChanged<bool> change,
) => ShowcaseToggle(
  label: label,
  property: property,
  value: value,
  onChanged: change,
);
Widget _choice<T>(
  String label,
  String property,
  T value,
  Map<T, String> options,
  ValueChanged<T> change,
) => ShowcaseChoice<T>(
  label: label,
  property: property,
  value: value,
  options: options,
  onChanged: change,
  controlKey: ValueKey('feedback-$property'),
);
