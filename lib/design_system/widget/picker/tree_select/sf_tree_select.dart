import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/spacing.dart';
import '../../action/icon_button/sf_icon_button.dart';
import '../../selection/checkbox/sf_checkbox.dart';
import 'tree_node.dart';

enum SfTreeSelectMode { single, multiple }

enum SfTreeSelectSelectionBehavior { independent, linked }

class SfTreeSelect<T> extends StatefulWidget {
  const SfTreeSelect.single({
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
  }) : mode = SfTreeSelectMode.single,
       selectedKeys = const {},
       onChanged = null,
       selectionBehavior = SfTreeSelectSelectionBehavior.independent;

  const SfTreeSelect.multiple({
    required this.nodes,
    required this.selectedKeys,
    required this.onChanged,
    this.initialExpandedKeys = const {},
    this.isSelectable,
    this.isEnabled,
    this.leadingBuilder,
    this.trailingBuilder,
    this.emptyMessage = '暂无可选项',
    this.selectionBehavior = SfTreeSelectSelectionBehavior.independent,
    super.key,
  }) : mode = SfTreeSelectMode.multiple,
       selectedKey = null,
       onSelected = null;

  final List<SfTreeNode<T>> nodes;
  final SfTreeSelectMode mode;
  final Object? selectedKey;
  final Set<Object> selectedKeys;
  final ValueChanged<SfTreeNode<T>>? onSelected;
  final ValueChanged<Set<Object>>? onChanged;
  final Set<Object> initialExpandedKeys;
  final bool Function(SfTreeNode<T> node)? isSelectable;
  final bool Function(SfTreeNode<T> node)? isEnabled;
  final Widget? Function(BuildContext context, SfTreeNode<T> node)?
  leadingBuilder;
  final Widget? Function(BuildContext context, SfTreeNode<T> node)?
  trailingBuilder;
  final String emptyMessage;
  final SfTreeSelectSelectionBehavior selectionBehavior;

  @override
  State<SfTreeSelect<T>> createState() => _SfTreeSelectState<T>();
}

class _SfTreeSelectState<T> extends State<SfTreeSelect<T>> {
  late final Set<Object> _expanded = Set.of(widget.initialExpandedKeys);
  late Set<Object> _selected = Set.of(widget.selectedKeys);

  @override
  void didUpdateWidget(covariant SfTreeSelect<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _selected = Set.of(widget.selectedKeys);
    final branches = <Object>{};
    void collect(List<SfTreeNode<T>> nodes) {
      for (final node in nodes) {
        if (node.children.isNotEmpty) {
          branches.add(node.key);
          collect(node.children);
        }
      }
    }

    collect(widget.nodes);
    _expanded.retainAll(branches);
  }

  Iterable<(SfTreeNode<T>, int)> _visibleNodes(
    List<SfTreeNode<T>> nodes, [
    int depth = 0,
  ]) sync* {
    for (final node in nodes) {
      yield (node, depth);
      if (_expanded.contains(node.key)) {
        yield* _visibleNodes(node.children, depth + 1);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.nodes.isEmpty) {
      return Center(
        child: Text(
          widget.emptyMessage,
          style: context.appTextStyles.listSupporting,
        ),
      );
    }
    final rows = _visibleNodes(widget.nodes).toList(growable: false);
    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final (node, depth) = rows[index];
        final enabled = widget.isEnabled?.call(node) ?? true;
        final selectable = widget.isSelectable?.call(node) ?? true;
        return _buildRow(context, node, depth, enabled, selectable);
      },
    );
  }

  Widget _buildRow(
    BuildContext context,
    SfTreeNode<T> node,
    int depth,
    bool enabled,
    bool selectable,
  ) {
    final hasChildren = node.children.isNotEmpty;
    final expanded = _expanded.contains(node.key);
    final selected = widget.mode == SfTreeSelectMode.single
        ? widget.selectedKey == node.key
        : _checkValue(node) == true;
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      key: ValueKey(node.key),
      container: true,
      selected: selected,
      expanded: hasChildren ? expanded : null,
      child: Material(
        color: Colors.transparent,
        child: Row(
          children: [
            if (widget.mode == SfTreeSelectMode.multiple)
              Padding(
                padding: EdgeInsetsDirectional.only(
                  start: AppSpacing.space8 + depth * AppSpacing.space20,
                ),
                child: SfCheckbox(
                  value: _checkValue(node),
                  semanticLabel: node.label,
                  onChanged: enabled && selectable
                      ? (_) => _toggle(node)
                      : null,
                ),
              )
            else
              SizedBox(width: AppSpacing.space8 + depth * AppSpacing.space20),
            Expanded(
              child: ListTile(
                contentPadding: const EdgeInsetsDirectional.only(
                  end: AppSpacing.space8,
                ),
                leading: widget.leadingBuilder?.call(context, node),
                title: Text(node.label),
                trailing: widget.trailingBuilder?.call(context, node),
                selected: selected,
                selectedColor: colors.primary,
                selectedTileColor: colors.secondaryContainer,
                enabled: enabled,
                onTap: enabled && selectable ? () => _select(node) : null,
              ),
            ),
            if (hasChildren)
              SfIconButton(
                tooltip: (expanded ? '收起' : '展开') + node.label,
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                onPressed: () => setState(() {
                  expanded
                      ? _expanded.remove(node.key)
                      : _expanded.add(node.key);
                }),
              )
            else
              const SizedBox(width: AppSpacing.space48),
          ],
        ),
      ),
    );
  }

  void _select(SfTreeNode<T> node) {
    if (widget.mode == SfTreeSelectMode.single) {
      widget.onSelected?.call(node);
    } else {
      _toggle(node);
    }
  }

  void _toggle(SfTreeNode<T> node) {
    final keys = _keysFor(node);
    final shouldSelect = keys.any((key) => !_selected.contains(key));
    setState(() {
      if (shouldSelect) {
        _selected.addAll(keys);
      } else {
        _selected.removeAll(keys);
      }
    });
    widget.onChanged?.call(Set.unmodifiable(_selected));
  }

  bool? _checkValue(SfTreeNode<T> node) {
    final keys = _keysFor(node);
    if (keys.isEmpty) return false;
    final count = keys.where(_selected.contains).length;
    return count == 0
        ? false
        : count == keys.length
        ? true
        : null;
  }

  List<Object> _keysFor(SfTreeNode<T> node) {
    if (widget.selectionBehavior == SfTreeSelectSelectionBehavior.independent) {
      final enabled = widget.isEnabled?.call(node) ?? true;
      final selectable = widget.isSelectable?.call(node) ?? true;
      return enabled && selectable ? [node.key] : const [];
    }
    final keys = <Object>[];
    void collect(SfTreeNode<T> current) {
      final enabled = widget.isEnabled?.call(current) ?? true;
      final selectable = widget.isSelectable?.call(current) ?? true;
      if (enabled && selectable) keys.add(current.key);
      for (final child in current.children) {
        collect(child);
      }
    }

    collect(node);
    return keys;
  }
}
