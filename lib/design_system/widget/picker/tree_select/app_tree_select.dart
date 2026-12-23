import 'package:flutter/material.dart';

import 'sf_tree_select.dart';
import 'tree_node.dart';

export 'tree_node.dart';

class AppTreeSelect<T> extends StatelessWidget {
  const AppTreeSelect({
    required this.nodes,
    required this.onSelected,
    this.selectedKey,
    this.initialExpandedKeys = const {},
    this.isSelectable,
    this.isEnabled,
    this.leadingBuilder,
    this.trailingBuilder,
    this.emptyMessage = '暂无可选项',
    super.key,
  });

  final List<TreeNode<T>> nodes;
  final ValueChanged<TreeNode<T>> onSelected;
  final Object? selectedKey;
  final Set<Object> initialExpandedKeys;
  final bool Function(TreeNode<T> node)? isSelectable;
  final bool Function(TreeNode<T> node)? isEnabled;
  final Widget? Function(BuildContext context, TreeNode<T> node)?
  leadingBuilder;
  final Widget? Function(BuildContext context, TreeNode<T> node)?
  trailingBuilder;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) => SfTreeSelect<T>.single(
    nodes: nodes,
    selectedKey: selectedKey,
    initialExpandedKeys: initialExpandedKeys,
    isSelectable: isSelectable,
    isEnabled: isEnabled,
    leadingBuilder: leadingBuilder,
    trailingBuilder: trailingBuilder,
    emptyMessage: emptyMessage,
    onSelected: onSelected,
  );
}
