import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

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
    return SfScaffold(
      body: ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(
          child: Column(
            children: [
              SfTopAppBar(
                title: example.title,
                subtitle: example.componentNames.split(' / ').first,
                actions: [
                  SfIconButton(
                    tooltip: '预览环境',
                    onPressed: () => widget.onEnvironment(context),
                    icon: const Icon(Icons.tune_rounded),
                  ),
                  SfIconButton(
                    tooltip: '恢复默认',
                    onPressed: () => setState(() => _revision++),
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: PageStorageKey('showcase-detail-${example.id}'),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space16,
                    AppSpacing.space12,
                    AppSpacing.space16,
                    AppSpacing.space24,
                  ),
                  child: Column(
                    key: ValueKey(_revision),
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: example.previewHasHeadings
                        ? AppSpacing.space24
                        : AppSpacing.space16,
                    children: [
                      if (example.playgroundBuilder case final builder?)
                        builder(context),
                      if (!example.previewHasHeadings &&
                          example.description.isNotEmpty)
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}
