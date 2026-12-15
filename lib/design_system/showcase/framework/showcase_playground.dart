import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

/// 精选参数预览的共享布局；状态由各组件族的面板管理。
class ShowcasePlayground extends StatelessWidget {
  const ShowcasePlayground({
    required this.preview,
    required this.controls,
    required this.onReset,
    this.previewOnPage = false,
    super.key,
  });
  final Widget preview;
  final List<Widget> controls;
  final VoidCallback onReset;
  final bool previewOnPage;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space16,
    children: [
      const AppSectionHeader(title: '预览'),
      ShowcasePreview(onPage: previewOnPage, child: preview),
      AppSectionHeader(
        title: '可调参数',
        trailing: TextButton(onPressed: onReset, child: const Text('恢复默认')),
      ),
      AppListSection(children: controls),
    ],
  );
}
