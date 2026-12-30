import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/token/typography.dart';

import 'showcase_controls.dart';
import 'showcase_preview.dart';
import 'showcase_stage.dart';

/// 精选参数预览的共享布局；状态由各组件族的面板管理。
class ShowcasePlayground extends StatelessWidget {
  const ShowcasePlayground({
    required this.preview,
    required this.controls,
    this.controlTabs,
    this.previewOnPage = false,
    super.key,
  });
  final Widget preview;
  final List<Widget> controls;
  final Widget? controlTabs;
  final bool previewOnPage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space16,
    children: [
      ShowcasePreview(onPage: previewOnPage, child: preview),
      SfListSection(children: [?controlTabs, ...controls]),
    ],
  );
}

/// 切换参数页签时保留预览子树和局部交互状态。
class ShowcaseTabbedPlayground extends StatefulWidget {
  const ShowcaseTabbedPlayground({
    super.key,
    required this.preview,
    required this.common,
    required this.appearance,
    required this.interaction,
    this.defaultBackground = ShowcaseBackground.dots,
    this.tabLabels = const ['常用', '外观', '交互'],
    this.backgroundTab = 1,
  }) : assert(tabLabels.length == 3);

  final Widget preview;
  final List<Widget> common, appearance, interaction;
  final ShowcaseBackground defaultBackground;
  final List<String> tabLabels;
  final int? backgroundTab;

  @override
  State<ShowcaseTabbedPlayground> createState() =>
      _ShowcaseTabbedPlaygroundState();
}

class _ShowcaseTabbedPlaygroundState extends State<ShowcaseTabbedPlayground>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(
    length: widget.tabLabels.length,
    vsync: this,
  );
  ShowcaseBackground? _background;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _tabs,
    child: ShowcaseStage(
      background: _background ?? widget.defaultBackground,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.space48 * 2),
        child: Center(heightFactor: 1, widthFactor: 1, child: widget.preview),
      ),
    ),
    builder: (context, preview) => ShowcasePlayground(
      preview: preview!,
      previewOnPage: true,
      controlTabs: LayoutBuilder(
        builder: (context, constraints) {
          final glyphWidth = MediaQuery.textScalerOf(
            context,
          ).scale(AppTypography.fontSizeMd);
          final tabWidth = widget.tabLabels.fold<double>(
            0,
            (width, label) =>
                width + glyphWidth * label.length + AppSpacing.space24,
          );
          final scrollable = tabWidth > constraints.maxWidth;
          return TabBar(
            controller: _tabs,
            isScrollable: scrollable,
            tabAlignment: scrollable ? TabAlignment.center : TabAlignment.fill,
            labelPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space12,
            ),
            tabs: [for (final label in widget.tabLabels) Tab(text: label)],
          );
        },
      ),
      controls: [
        ...[widget.common, widget.appearance, widget.interaction][_tabs.index],
        if (_tabs.index == widget.backgroundTab)
          ShowcaseChoice(
            label: '预览背景',
            controlKey: const ValueKey('showcase-stage-background'),
            value: _background ?? widget.defaultBackground,
            options: const {
              ShowcaseBackground.dots: '点阵',
              ShowcaseBackground.card: '纯色',
              ShowcaseBackground.accent: '主题色',
              ShowcaseBackground.landscape: '风景图',
            },
            onChanged: (v) => setState(() => _background = v),
          ),
      ],
    ),
  );
}
