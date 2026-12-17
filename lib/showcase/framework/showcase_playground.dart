import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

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
      AppListSection(children: [?controlTabs, ...controls]),
    ],
  );
}
