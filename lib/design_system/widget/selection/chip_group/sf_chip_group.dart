import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../token/motion.dart';
import '../chip/sf_chip.dart';

enum SfChipLayout { wrap, equalWidth, scroll }

@immutable
class SfChipOption<T> {
  const SfChipOption({
    required this.value,
    required this.label,
    this.leading,
    this.trailing,
    this.enabled = true,
  });
  final T value;
  final String label;
  final Widget? leading, trailing;
  final bool enabled;
}

class SfChipGroup<T> extends StatefulWidget {
  const SfChipGroup.single({
    super.key,
    required this.options,
    required T selected,
    required ValueChanged<T>? onChanged,
    this.layout = SfChipLayout.wrap,
    this.enabled = true,
    this.style = const SfChipStyle(),
    this.showCheckmark = false,
    this.collapsedMaxRows,
    this.hapticFeedback = true,
    this.pressScaleEnabled = true,
  }) : selected = selected,
       _singleChanged = onChanged,
       selectedValues = null,
       _multipleChanged = null,
       selectionRequired = true,
       maxSelections = null,
       assert(
         collapsedMaxRows == null ||
             (layout == SfChipLayout.wrap && collapsedMaxRows > 0),
       );

  const SfChipGroup.multiple({
    super.key,
    required this.options,
    required Set<T> selected,
    required ValueChanged<Set<T>>? onChanged,
    this.layout = SfChipLayout.wrap,
    this.enabled = true,
    this.style = const SfChipStyle(),
    this.showCheckmark = true,
    this.collapsedMaxRows,
    this.hapticFeedback = true,
    this.pressScaleEnabled = true,
    this.selectionRequired = false,
    this.maxSelections,
  }) : selected = null,
       _singleChanged = null,
       selectedValues = selected,
       _multipleChanged = onChanged,
       assert(maxSelections == null || maxSelections > 0),
       assert(
         collapsedMaxRows == null ||
             (layout == SfChipLayout.wrap && collapsedMaxRows > 0),
       );

  final List<SfChipOption<T>> options;
  final T? selected;
  final Set<T>? selectedValues;
  final ValueChanged<T>? _singleChanged;
  final ValueChanged<Set<T>>? _multipleChanged;
  final SfChipLayout layout;
  final SfChipStyle style;
  final bool enabled,
      showCheckmark,
      selectionRequired,
      hapticFeedback,
      pressScaleEnabled;
  final int? maxSelections, collapsedMaxRows;
  @override
  State<SfChipGroup<T>> createState() => _SfChipGroupState<T>();
}

class _SfChipGroupState<T> extends State<SfChipGroup<T>>
    with SingleTickerProviderStateMixin {
  late final _reflow = AnimationController(
    vsync: this,
    duration: AppMotion.durationStandard,
    value: 1,
  );
  Set<int> _hidden = const {};
  @override
  void didUpdateWidget(SfChipGroup<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.collapsedMaxRows != widget.collapsedMaxRows) {
      _expanded = false;
      _hidden = const {};
    }
    if (!listEquals(
      oldWidget.options.map((item) => item.value).toList(),
      widget.options.map((item) => item.value).toList(),
    )) {
      _reflow.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _reflow.dispose();
    super.dispose();
  }

  void _syncFocus(Set<int> hidden) {
    if (mounted && !setEquals(_hidden, hidden)) {
      setState(() => _hidden = hidden);
    }
  }

  bool _expanded = false;
  double get _spacing => widget.style.size.spacing;
  bool get _enabled =>
      widget.enabled &&
      (widget._singleChanged != null || widget._multipleChanged != null);

  Widget _chip(SfChipOption<T> option) {
    final values = widget.selectedValues;
    final selected =
        values?.contains(option.value) ?? (option.value == widget.selected);
    final limit = widget.maxSelections;
    final blocked =
        values != null &&
        (selected
            ? widget.selectionRequired && values.length == 1
            : limit != null && values.length >= limit);
    return SfChip(
      key: ValueKey<T>(option.value),
      label: option.label,
      leading: option.leading,
      trailing: option.trailing,
      selected: selected,
      style: widget.style,
      enabled: _enabled && option.enabled && !blocked,
      showCheckmark: widget.showCheckmark,
      pressScaleEnabled: widget.pressScaleEnabled,
      hapticFeedback: widget.hapticFeedback && (values != null || !selected),
      onSelected: (next) {
        if (values == null) {
          if (next) widget._singleChanged?.call(option.value);
          return;
        }
        final updated = Set<T>.of(values);
        if (next) {
          updated.add(option.value);
        } else {
          updated.remove(option.value);
        }
        widget._multipleChanged?.call(updated);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.options.map((option) => option.value).toSet().length ==
          widget.options.length,
      '选项值必须唯一',
    );
    final chips = widget.options.map(_chip).toList();
    final reduce = MediaQuery.disableAnimationsOf(context);
    final content = switch (widget.layout) {
      SfChipLayout.equalWidth => Row(
        spacing: _spacing,
        children: [
          for (final chip in chips) Expanded(key: chip.key, child: chip),
        ],
      ),
      SfChipLayout.scroll => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(spacing: _spacing, children: chips),
      ),
      SfChipLayout.wrap => _ChipWrap(
        spacing: _spacing,
        hidden: _hidden,
        onHiddenChanged: _syncFocus,
        maxRows: widget.collapsedMaxRows,
        expanded: _expanded,
        toggle: _enabled ? () => setState(() => _expanded = !_expanded) : null,
        reflow: reduce ? const AlwaysStoppedAnimation(1.0) : _reflow,
        children: chips,
      ),
    };
    return AnimatedSize(
      alignment: AlignmentDirectional.topStart,
      curve: AppMotion.curveDecelerate,
      duration: reduce ? Duration.zero : AppMotion.durationStandard,
      child: content,
    );
  }
}

/// 按 Wrap 实际排出的行折叠，包含自定义插槽和系统文字缩放。
class _ChipWrap extends MultiChildRenderObjectWidget {
  _ChipWrap({
    required this.spacing,
    required this.maxRows,
    required this.expanded,
    required this.reflow,
    required this.onHiddenChanged,
    required Set<int> hidden,
    required VoidCallback? toggle,
    required List<Widget> children,
  }) : super(
         children: [
           for (final (index, child) in children.indexed)
             ExcludeFocus(
               key: child.key,
               excluding: maxRows != null && hidden.contains(index),
               child: child,
             ),
           if (maxRows != null)
             ExcludeFocus(
               excluding: hidden.contains(children.length),
               child: SfChip.action(
                 label: expanded ? '收起' : '展开',
                 leading: Icon(
                   expanded ? Icons.expand_less : Icons.expand_more,
                 ),
                 onPressed: toggle,
               ),
             ),
         ],
       );
  final double spacing;
  final int? maxRows;
  final bool expanded;
  final Animation<double> reflow;
  final ValueChanged<Set<int>> onHiddenChanged;
  @override
  _RenderChipWrap createRenderObject(BuildContext context) => _RenderChipWrap()
    ..textDirection = Directionality.of(context)
    ..spacing = spacing
    ..runSpacing = spacing
    ..configure(maxRows, expanded, reflow, onHiddenChanged);
  @override
  void updateRenderObject(BuildContext context, _RenderChipWrap renderObject) {
    renderObject
      ..textDirection = Directionality.of(context)
      ..spacing = spacing
      ..runSpacing = spacing
      ..configure(maxRows, expanded, reflow, onHiddenChanged);
  }
}

class _RenderChipWrap extends RenderWrap {
  int? _maxRows;
  bool _expanded = false;
  Animation<double>? _reflow;
  late ValueChanged<Set<int>> _onHiddenChanged;
  final _starts = <RenderBox, Offset>{};
  Set<int> _lastHidden = const {};
  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _reflow?.addListener(_animate);
  }

  @override
  void detach() {
    _reflow?.removeListener(_animate);
    super.detach();
  }

  void _animate() {
    if (_reflow!.value == 1) _starts.clear();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  void configure(
    int? maxRows,
    bool expanded,
    Animation<double> reflow,
    ValueChanged<Set<int>> onHiddenChanged,
  ) {
    _onHiddenChanged = onHiddenChanged;
    if (_reflow != reflow) {
      if (attached) _reflow?.removeListener(_animate);
      _reflow = reflow;
      if (attached) reflow.addListener(_animate);
      _starts.clear();
      markNeedsPaint();
    }
    if (maxRows == _maxRows && expanded == _expanded) return;
    _maxRows = maxRows;
    _expanded = expanded;
    markNeedsLayout();
  }

  final _hidden = <RenderBox>{};
  @override
  void performLayout() {
    final children = getChildrenAsList();
    if (_reflow!.value == 0) {
      final previous = Map.of(_starts);
      _starts.clear();
      for (final child in children) {
        if (child.hasSize && !_hidden.contains(child)) {
          _starts[child] = previous[child] ?? _offset(child);
        }
      }
    }
    super.performLayout();
    _hidden.clear();
    final limit = _maxRows;
    final toggle = lastChild;
    if (limit == null || toggle == null) {
      _lastHidden = const {};
      return;
    }
    final items = getChildrenAsList()..removeLast();
    Offset offset(RenderBox child) =>
        (child.parentData! as WrapParentData).offset;
    final rows = <double>{};
    for (final child in items) {
      rows.add(offset(child).dy);
      if (!_expanded && rows.length > limit) _hidden.add(child);
    }
    if (_hidden.isNotEmpty) {
      while (items.isNotEmpty && _hidden.contains(items.last)) {
        items.removeLast();
      }
      final rtl = textDirection == TextDirection.rtl;
      final top = offset(items.last).dy;
      double start(RenderBox child) => rtl
          ? size.width - offset(child).dx - child.size.width
          : offset(child).dx;
      double next = 0;
      while (items.isNotEmpty && offset(items.last).dy == top) {
        final child = items.last;
        next = start(child) + child.size.width + spacing;
        if (next + toggle.size.width <= size.width) break;
        _hidden.add(items.removeLast());
        next = 0;
      }
      (toggle.parentData! as WrapParentData).offset = Offset(
        rtl ? size.width - next - toggle.size.width : next,
        top,
      );
    } else if (rows.length <= limit) {
      _hidden.add(toggle);
    }
    final hidden = {
      for (final (index, child) in children.indexed)
        if (_hidden.contains(child)) index,
    };
    if (!setEquals(_lastHidden, hidden)) {
      _lastHidden = hidden;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) _onHiddenChanged(_lastHidden);
      });
    }
    final bottom = children
        .where((child) => !_hidden.contains(child))
        .fold(
          0.0,
          (height, child) => (offset(child).dy + child.size.height).clamp(
            height,
            double.infinity,
          ),
        );
    size = constraints.constrain(Size(size.width, bottom));
  }

  Offset _offset(RenderBox child) {
    final target = (child.parentData! as WrapParentData).offset;
    final start = _starts[child];
    if (start == null) return target;
    return Offset.lerp(
      start,
      target,
      AppMotion.curveDecelerate.transform(_reflow!.value),
    )!;
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    final offset = _offset(child);
    transform.translateByDouble(offset.dx, offset.dy, 0, 1);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in getChildrenAsList()) {
      if (!_hidden.contains(child)) {
        context.paintChild(child, offset + _offset(child));
      }
    }
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    for (final child in getChildrenAsList()) {
      if (!_hidden.contains(child)) visitor(child);
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in getChildrenAsList().reversed) {
      if (_hidden.contains(child)) continue;
      if (result.addWithPaintOffset(
        offset: _offset(child),
        position: position,
        hitTest: (result, position) =>
            child.hitTest(result, position: position),
      )) {
        return true;
      }
    }
    return false;
  }
}
