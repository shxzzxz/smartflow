import 'package:flutter/material.dart';

import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../model/manual_article.dart';

/// 使用手册分类标签，用于文章页眉。
class ManualCategoryTag extends StatelessWidget {
  const ManualCategoryTag({required this.label, super.key});

  final String label;

  @override
  Widget build(BuildContext context) =>
      SfLabel(label: label, tone: SfStatusTone.primary);
}

/// 手册文章行：标题 + 摘要 + 箭头，与「设置」页行样式一致。
class ManualArticleRow extends StatelessWidget {
  const ManualArticleRow({
    required this.article,
    required this.onTap,
    super.key,
  });

  final ManualArticle article;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SfListItem.navigation(
    title: article.title,
    description: article.summary,
    style: const SfListItemStyle(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.space16,
        vertical: AppSpacing.space12,
      ),
    ),
    onTap: onTap,
  );
}
