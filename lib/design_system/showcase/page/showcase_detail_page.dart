import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class ShowcaseDetailPage extends StatefulWidget {
  const ShowcaseDetailPage({
    required this.example,
    required this.onEnvironment,
    super.key,
  });
  final ShowcaseExample example;
  final ValueChanged<BuildContext> onEnvironment;
  @override
  State<ShowcaseDetailPage> createState() => _ShowcaseDetailPageState();
}

class _ShowcaseDetailPageState extends State<ShowcaseDetailPage> {
  var _revision = 0;
  @override
  Widget build(BuildContext context) {
    final example = widget.example;
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: example.title,
              subtitle: example.componentNames.split(' / ').first,
              actions: [
                AppHeaderIconButton(
                  tooltip: '预览环境',
                  onPressed: () => widget.onEnvironment(context),
                  icon: Icons.tune_rounded,
                ),
                AppHeaderIconButton(
                  tooltip: '恢复默认',
                  onPressed: () => setState(() => _revision++),
                  icon: Icons.refresh_rounded,
                ),
              ],
            ),
            Expanded(
              child: SingleChildScrollView(
                key: PageStorageKey('showcase-detail-${example.id}'),
                padding: const EdgeInsets.all(AppSpacing.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.space16,
                  children: [
                    KeyedSubtree(
                      key: ValueKey(_revision),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpacing.space16,
                        children: [
                          if (example.playgroundBuilder case final builder?)
                            builder(context),
                          AppSectionHeader(
                            title: example.playgroundBuilder == null
                                ? '预览'
                                : '典型示例',
                          ),
                          ShowcasePreview(
                            key: ValueKey('showcase-fixed-${example.id}'),
                            onPage: example.previewOnPage,
                            child: example.previewBuilder(context),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      example.description,
                      style: context.appTextStyles.listSupporting,
                    ),
                    if (example.componentNames.contains(' / '))
                      Text(
                        example.componentNames,
                        style: context.appTextStyles.listSupporting,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
