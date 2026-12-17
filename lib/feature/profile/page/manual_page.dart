import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import '../data/manual_catalog.dart';
import '../model/manual_article.dart';
import '../widget/manual_widgets.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class ManualPage extends StatefulWidget {
  const ManualPage({super.key});

  @override
  State<ManualPage> createState() => _ManualPageState();
}

class _ManualPageState extends State<ManualPage> {
  String _query = '';

  List<MapEntry<String, List<ManualArticle>>> get _groups {
    final groups = <String, List<ManualArticle>>{};
    for (final category in manualCategories.skip(1)) {
      final inCategory = manualArticles
          .where(
            (article) =>
                article.category == category && article.matches(_query),
          )
          .toList();
      if (inCategory.isNotEmpty) {
        groups[category] = inCategory;
      }
    }
    return groups.entries.toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    final groups = _groups;

    return AppScaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(title: '使用手册'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space20,
                  AppSpacing.space8,
                  AppSpacing.space20,
                  AppSpacing.space32,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space4,
                    ),
                    child: Text(
                      '从记录第一笔账开始，逐步理解账户、交易和信贷功能。',
                      style: styles.pageSubtitle,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space16),
                  SearchBar(
                    leading: const Icon(RemixIcons.search_line),
                    hintText: '搜索手册',
                    onChanged: (value) => setState(() => _query = value),
                    trailing: [
                      if (_query.isNotEmpty)
                        SfIconButton(
                          tooltip: '清除搜索',
                          icon: const Icon(RemixIcons.close_line),
                          onPressed: () => setState(() => _query = ''),
                        ),
                    ],
                  ),
                  if (groups.isEmpty) ...[
                    const SizedBox(height: AppSpacing.space24),
                    const _ManualEmptyState(),
                  ] else
                    for (final group in groups) ...[
                      const SizedBox(height: AppSpacing.space24),
                      _ManualSection(
                        category: group.key,
                        articles: group.value,
                      ),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ManualSection extends StatelessWidget {
  const _ManualSection({required this.category, required this.articles});

  final String category;
  final List<ManualArticle> articles;

  @override
  Widget build(BuildContext context) {
    return AppListSection(
      header: AppSectionHeader(
        title: category,
        trailing: Text(
          '${articles.length} 篇',
          style: context.appTextStyles.listSupporting,
        ),
      ),
      children: [
        for (final article in articles)
          ManualArticleRow(
            article: article,
            onTap: () => context.push('/profile/manual/${article.slug}'),
          ),
      ],
    );
  }
}

class _ManualEmptyState extends StatelessWidget {
  const _ManualEmptyState();

  @override
  Widget build(BuildContext context) {
    return AppSurface(
      variant: AppSurfaceVariant.outlined,
      child: AppEmptyState(
        icon: const Icon(RemixIcons.search_eye_line, size: 32),
        title: '没有找到相关内容',
        message: '可以换一个关键词试试。',
      ),
    );
  }
}
