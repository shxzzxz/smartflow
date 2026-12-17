import 'package:smartflow/design_system/widget/action/icon_button/sf_icon_button.dart';
import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/spacing.dart';
import 'tree_node.dart';

export 'tree_node.dart';

/// An embeddable tree selector with independent selection and expansion.
///
/// The consumer owns selection rules, row content, the surrounding page/sheet
/// and subsequent navigation.
class AppTreeSelect<T> extends StatefulWidget {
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
  State<AppTreeSelect<T>> createState() => _AppTreeSelectState<T>();
}

class _AppTreeSelectState<T> extends State<AppTreeSelect<T>> {
  late final Set<Object> _expandedKeys = {...widget.initialExpandedKeys};

  @override
  void didUpdateWidget(covariant AppTreeSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final branchKeys = <Object>{};
    void collect(List<TreeNode<T>> nodes) {
      for (final node in nodes) {
        if (node.children.isNotEmpty) {
          branchKeys.add(node.key);
          collect(node.children);
        }
      }
    }

    collect(widget.nodes);
    _expandedKeys.retainAll(branchKeys);
  }

  Iterable<(TreeNode<T>, int)> _visibleNodes(
    List<TreeNode<T>> nodes, [
    int depth = 0,
  ]) sync* {
    for (final node in nodes) {
      yield (node, depth);
      if (_expandedKeys.contains(node.key)) {
        yield* _visibleNodes(node.children, depth + 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.nodes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space24),
          child: Text(
            widget.emptyMessage,
            style: context.appTextStyles.listSupporting,
          ),
        ),
      );
    }
    final rows = _visibleNodes(widget.nodes).toList(growable: false);
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final (node, depth) = rows[index];
        final selectable = widget.isSelectable?.call(node) ?? true;
        final enabled = widget.isEnabled?.call(node) ?? true;
        final selected = widget.selectedKey == node.key;
        final expanded = _expandedKeys.contains(node.key);
        final hasChildren = node.children.isNotEmpty;
        final colors = Theme.of(context).colorScheme;
        return Semantics(
          key: ValueKey(node.key),
          container: true,
          expanded: hasChildren ? expanded : null,
          child: Row(
            children: [
              Expanded(
                child: ListTile(
                  contentPadding: EdgeInsetsDirectional.only(
                    start: AppSpacing.space16 + depth * AppSpacing.space24,
                    end: AppSpacing.space8,
                  ),
                  leading: widget.leadingBuilder?.call(context, node),
                  title: Text(node.label),
                  trailing: widget.trailingBuilder?.call(context, node),
                  selected: selected,
                  selectedColor: colors.primary,
                  selectedTileColor: colors.primaryContainer,
                  enabled: enabled,
                  onTap: selectable && enabled
                      ? () => widget.onSelected(node)
                      : null,
                ),
              ),
              if (hasChildren)
                SfIconButton(
                  tooltip: '${expanded ? '收起' : '展开'}${node.label}',
                  icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                  onPressed: () => setState(() {
                    if (expanded) {
                      _expandedKeys.remove(node.key);
                    } else {
                      _expandedKeys.add(node.key);
                    }
                  }),
                )
              else
                const SizedBox(width: AppSpacing.space48),
            ],
          ),
        );
      },
    );
  }
}
