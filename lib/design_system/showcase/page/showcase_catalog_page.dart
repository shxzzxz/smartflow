import 'package:flutter/material.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/showcase/catalog/showcase_catalog.dart';
import 'package:smartflow/design_system/showcase/page/showcase_detail_page.dart';

/// 首页浏览分类；进入分类后只展示该分类的组件，搜索保留在各自路由内。
class ShowcaseCatalogPage extends StatefulWidget {
  const ShowcaseCatalogPage({
    required this.onEnvironment,
    this.category,
    this.onExit,
    super.key,
  });
  final ValueChanged<BuildContext> onEnvironment;
  final ShowcaseCategory? category;
  final VoidCallback? onExit;
  @override
  State<ShowcaseCatalogPage> createState() => _ShowcaseCatalogPageState();
}

class _ShowcaseCatalogPageState extends State<ShowcaseCatalogPage> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  var _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _changeQuery(String value) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() => _query = value);
  }

  void _openExample(ShowcaseExample example) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: '/showcase/${example.id}'),
        builder: (_) => ShowcaseDetailPage(
          example: example,
          onEnvironment: widget.onEnvironment,
        ),
      ),
    );
  }

  Widget _categoryTile(ShowcaseCategory category) {
    final count = showcaseExamples
        .where((example) => example.category == category.title)
        .length;
    final colors = Theme.of(context).colorScheme;
    return ListTile(
      key: ValueKey('showcase-category-${category.id}'),
      leading: Icon(category.icon, color: colors.primary),
      title: Text(category.title, style: context.appTextStyles.listTitle),
      subtitle: Text(
        category.description,
        style: context.appTextStyles.listSupporting,
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$count', style: context.appTextStyles.listSupporting),
          Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
        ],
      ),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: '/showcase/category/${category.id}'),
          builder: (_) => ShowcaseCatalogPage(
            category: category,
            onEnvironment: widget.onEnvironment,
          ),
        ),
      ),
    );
  }

  Widget _exampleTile(ShowcaseExample example, {required bool globalSearch}) =>
      ListTile(
        key: ValueKey('showcase-entry-${example.id}'),
        title: Text(example.title, style: context.appTextStyles.listTitle),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (globalSearch)
              Text(
                example.category,
                style: context.appTextStyles.listSupporting,
              ),
            Text(
              example.componentNames,
              style: context.appTextStyles.listSupporting,
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _openExample(example),
      );

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final query = _query.trim().toLowerCase();
    final browsingCategories = category == null && query.isEmpty;
    final examples = showcaseExamples.where(
      (example) =>
          (category == null || example.category == category.title) &&
          (query.isEmpty || example.matches(query)),
    );
    final actions = [
      AppHeaderIconButton(
        tooltip: '预览环境',
        onPressed: () => widget.onEnvironment(context),
        icon: Icons.tune_rounded,
      ),
    ];
    return AppScaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (category == null)
              AppPageHeader(
                title: '组件',
                showBackButton: false,
                leading: widget.onExit == null
                    ? null
                    : AppHeaderIconButton(
                        tooltip: '返回',
                        onPressed: widget.onExit,
                        icon: Icons.arrow_back_rounded,
                      ),
                actions: actions,
              )
            else
              AppPageHeader(title: category.title, actions: actions),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space16,
                vertical: AppSpacing.space8,
              ),
              child: SearchBar(
                controller: _searchController,
                hintText: category == null ? '搜索组件' : '搜索${category.title}',
                leading: const Icon(Icons.search_rounded),
                trailing: [
                  if (_query.isNotEmpty)
                    IconButton(
                      tooltip: '清除搜索',
                      onPressed: () {
                        _searchController.clear();
                        _changeQuery('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
                ],
                onChanged: _changeQuery,
              ),
            ),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(AppSpacing.space16),
                children: [
                  if (browsingCategories)
                    for (final group in showcaseCategoryGroups) ...[
                      AppListSection(
                        header: AppSectionHeader(title: group),
                        children: [
                          for (final category in showcaseCategoryEntries)
                            if (category.group == group)
                              _categoryTile(category),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.space24),
                    ]
                  else if (examples.isEmpty)
                    const AppEmptyState(
                      icon: Icon(Icons.search_off_rounded),
                      title: '未找到匹配组件',
                    )
                  else
                    AppListSection(
                      children: [
                        for (final example in examples)
                          _exampleTile(example, globalSearch: category == null),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
