import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/motion.dart';
import '../../../token/radius.dart';
import '../../../token/spacing.dart';
import '../../../util/app_motion_builder.dart';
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
  Set<Object> _entering = const {};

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
    final indexes = {
      for (var index = 0; index < rows.length; index++)
        ValueKey(rows[index].$1.key): index,
    };
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return ListView.builder(
      itemCount: rows.length,
      findChildIndexCallback: (key) => indexes[key],
      itemBuilder: (context, index) {
        final (node, depth) = rows[index];
        final enabled = widget.isEnabled?.call(node) ?? true;
        final selectable = widget.isSelectable?.call(node) ?? true;
        return TweenAnimationBuilder<double>(
          key: ValueKey(node.key),
          duration: _entering.contains(node.key) && !reduceMotion
              ? AppMotion.durationStandard
              : Duration.zero,
          curve: AppMotion.dialogDecelerate,
          tween: Tween(begin: 0.0, end: 1.0),
          builder: (context, progress, child) => reduceMotion
              ? child!
              : Opacity(
                  opacity: .65 + .35 * progress,
                  child: Transform.translate(
                    offset: Offset(0, (progress - 1) * AppSpacing.space8),
                    child: child,
                  ),
                ),
          child: _buildRow(context, node, depth, enabled, selectable),
        );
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
    final multiple = widget.mode == SfTreeSelectMode.multiple;
    final checked = multiple ? _checkValue(node) : false;
    final selected = widget.mode == SfTreeSelectMode.single
        ? widget.selectedKey == node.key
        : checked == true;
    final canSelect =
        enabled &&
        selectable &&
        (multiple ? widget.onChanged != null : widget.onSelected != null);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.durationStandard;
    final colors = Theme.of(context).colorScheme;
    final indent = AppSpacing.space8 + depth.clamp(0, 5) * AppSpacing.space20;
    return Semantics(
      container: true,
      selected: selected,
      expanded: hasChildren ? expanded : null,
      child: Material(
        color: Colors.transparent,
        child: Row(
          children: [
            if (multiple)
              Padding(
                padding: EdgeInsetsDirectional.only(start: indent),
                child: SfCheckbox(
                  value: checked,
                  semanticLabel: node.label,
                  onChanged: canSelect ? (_) => _toggle(node) : null,
                ),
              )
            else
              SizedBox(width: indent),
            Expanded(
              child: AppMotionBuilder<double>(
                duration: duration,
                tween: Tween(end: selected ? 1.0 : 0.0),
                builder: (context, progress, child) => Material(
                  animationDuration: Duration.zero,
                  color: Color.lerp(
                    Colors.transparent,
                    colors.primaryContainer,
                    progress,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.radiusLg),
                  clipBehavior: Clip.antiAlias,
                  child: child,
                ),
                child: ListTile(
                  contentPadding: const EdgeInsetsDirectional.only(
                    end: AppSpacing.space8,
                  ),
                  leading: widget.leadingBuilder?.call(context, node),
                  title: Text(node.label),
                  trailing: widget.trailingBuilder?.call(context, node),
                  selected: selected,
                  selectedColor: colors.onPrimaryContainer,
                  enabled: enabled,
                  onTap: canSelect ? () => _select(node) : null,
                ),
              ),
            ),
            if (hasChildren)
              SfIconButton(
                tooltip: (expanded ? '收起' : '展开') + node.label,
                icon: AnimatedRotation(
                  turns: expanded ? .5 : 0,
                  duration: duration,
                  curve: AppMotion.dialogDecelerate,
                  child: const Icon(Icons.expand_more),
                ),
                onPressed: () => setState(() {
                  if (expanded) {
                    _expanded.remove(node.key);
                    _entering = const {};
                  } else {
                    _expanded.add(node.key);
                    _entering = {
                      for (final (child, _) in _visibleNodes(node.children))
                        child.key,
                    };
                  }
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
