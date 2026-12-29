import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:remixicon/remixicon.dart';
import '../header_stage.dart';

const _samples = [
  SfNavigationDestination(
    value: 'explore',
    label: '发现',
    icon: RemixIcons.compass_3_line,
    selectedIcon: RemixIcons.compass_3_fill,
  ),
  SfNavigationDestination(
    value: 'favorites',
    label: '收藏',
    icon: RemixIcons.star_line,
    selectedIcon: RemixIcons.star_fill,
  ),
  SfNavigationDestination(
    value: 'messages',
    label: '消息',
    icon: RemixIcons.message_2_line,
    selectedIcon: RemixIcons.message_2_fill,
    showBadge: true,
  ),
];

const _destinations = [
  SfNavigationDestination(
    value: 'home',
    label: '首页',
    icon: RemixIcons.home_4_line,
    selectedIcon: RemixIcons.home_4_fill,
  ),
  SfNavigationDestination(
    value: 'calendar',
    label: '日历',
    icon: RemixIcons.calendar_line,
    selectedIcon: RemixIcons.calendar_fill,
  ),
  SfNavigationDestination(
    value: 'assets',
    label: '资产',
    icon: RemixIcons.wallet_3_line,
    selectedIcon: RemixIcons.wallet_3_fill,
  ),
  SfNavigationDestination(
    value: 'reports',
    label: '报表',
    icon: RemixIcons.pie_chart_line,
    selectedIcon: RemixIcons.pie_chart_fill,
  ),
  SfNavigationDestination(
    value: 'messages',
    label: '消息',
    icon: RemixIcons.message_2_line,
    selectedIcon: RemixIcons.message_2_fill,
    showBadge: true,
  ),
  SfNavigationDestination(
    value: 'profile',
    label: '我的',
    icon: RemixIcons.user_3_line,
    selectedIcon: RemixIcons.user_3_fill,
  ),
];

class BottomNavigationPlayground extends StatefulWidget {
  const BottomNavigationPlayground({super.key});
  @override
  State<BottomNavigationPlayground> createState() =>
      _BottomNavigationPlaygroundState();
}

class _BottomNavigationPlaygroundState
    extends State<BottomNavigationPlayground> {
  var _variant = SfBottomNavigationVariant.floating;
  var _material = SfSurfaceFinish.glass;
  var _labels = SfNavigationLabelBehavior.all;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    preview: NavigationStage(
      child: _DemoBar(
        destinations: _samples,
        variant: _variant,
        material: _material,
        labels: _labels,
      ),
    ),
    controls: [
      ShowcaseChoice(
        label: '布局',
        property: 'variant',
        value: _variant,
        options: const {
          SfBottomNavigationVariant.fixed: '固定',
          SfBottomNavigationVariant.floating: '悬浮',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseChoice(
        label: '材质',
        property: 'material',
        value: _material,
        options: navigationFinishes,
        onChanged: (value) => setState(() => _material = value),
      ),
      ShowcaseChoice(
        label: '标签',
        property: 'labelBehavior',
        value: _labels,
        options: const {
          SfNavigationLabelBehavior.all: '全部显示',
          SfNavigationLabelBehavior.selectedOnly: '仅选中项',
          SfNavigationLabelBehavior.none: '隐藏',
        },
        onChanged: (value) => setState(() => _labels = value),
      ),
    ],
  );
}

class BottomNavigationPreview extends StatelessWidget {
  const BottomNavigationPreview({super.key});
  @override
  Widget build(BuildContext context) => const Column(
    spacing: AppSpacing.space16,
    children: [
      ShowcaseState(
        label: '固定 · 磨砂',
        child: NavigationStage(
          child: _DemoBar(
            variant: SfBottomNavigationVariant.fixed,
            material: SfSurfaceFinish.frosted,
            labels: SfNavigationLabelBehavior.selectedOnly,
          ),
        ),
      ),
      ShowcaseState(
        label: '悬浮 · 纯图标',
        child: NavigationStage(
          child: _DemoBar(
            variant: SfBottomNavigationVariant.floating,
            material: SfSurfaceFinish.flat,
            labels: SfNavigationLabelBehavior.none,
          ),
        ),
      ),
    ],
  );
}

class _DemoBar extends StatefulWidget {
  const _DemoBar({
    this.destinations = _destinations,
    required this.variant,
    required this.material,
    required this.labels,
  });
  final List<SfNavigationDestination<String>> destinations;
  final SfBottomNavigationVariant variant;
  final SfSurfaceFinish material;
  final SfNavigationLabelBehavior labels;
  @override
  State<_DemoBar> createState() => _DemoBarState();
}

class _DemoBarState extends State<_DemoBar> {
  late var _selected = widget.destinations.first.value;
  @override
  Widget build(BuildContext context) => SfBottomNavigationBar<String>(
    variant: widget.variant,
    material: widget.material,
    labelBehavior: widget.labels,
    destinations: widget.destinations,
    selected: _selected,
    onDestinationSelected: (value) => setState(() => _selected = value),
  );
}
