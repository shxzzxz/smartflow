import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/tree_select/app_tree_select.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon_bubble.dart';

import 'category_fixtures.dart';

class CategoryTreeSelectPreview extends StatefulWidget {
  const CategoryTreeSelectPreview({super.key});

  @override
  State<CategoryTreeSelectPreview> createState() =>
      _CategoryTreeSelectPreviewState();
}

class _CategoryTreeSelectPreviewState extends State<CategoryTreeSelectPreview> {
  late final _nodes = <TreeNode<Account>>[
    TreeNode(
      key: 'dining',
      label: '餐饮',
      data: sampleCategory('dining', '餐饮', 'meal'),
      children: [
        TreeNode(
          key: 'lunch',
          label: '午餐',
          data: sampleCategory('lunch', '午餐', 'bowl-line'),
        ),
      ],
    ),
    TreeNode(
      key: 'transport',
      label: '交通',
      data: sampleCategory('transport', '交通', 'metro'),
    ),
  ];
  Object? _selectedKey;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: AppSpacing.space48 * 5,
    child: AppTreeSelect<Account>(
      nodes: _nodes,
      selectedKey: _selectedKey,
      initialExpandedKeys: const {'dining'},
      leadingBuilder: (_, node) => BusinessIconBubble(
        size: AppSpacing.space40,
        child: BusinessIcon(
          iconRef: node.data.iconKey,
          size: AppSpacing.space24,
        ),
      ),
      onSelected: (node) => setState(() => _selectedKey = node.key),
    ),
  );
}
