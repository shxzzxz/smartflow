import 'package:flutter/material.dart';

import '../../theme/app_text_styles.dart';
import '../../token/component.dart';
import '../../token/spacing.dart';
import '../action/button/sf_button.dart';
import '../action/button/sf_button_style.dart';
import '../overlay/bottom_sheet/sf_bottom_sheet.dart';
import '../selection/checkbox/sf_checkbox.dart';
import 'sf_picker.dart';

enum SfCascaderMode { single, multiple }

enum SfCascaderLayout { columns, tabs, step }

enum SfCascaderSelectionBehavior { includeNode, descendantsOnly }

Iterable<T> _selectableValues<T>(
  SfPickerOption<T> option,
  SfCascaderSelectionBehavior behavior,
) sync* {
  final value = option.value;
  if (option.enabled &&
      value != null &&
      (behavior == SfCascaderSelectionBehavior.includeNode ||
          option.children.isEmpty)) {
    yield value;
  }
  for (final child in option.children) {
    yield* _selectableValues(child, behavior);
  }
}

Future<T?> showSfSingleCascaderSheet<T>({
  required BuildContext context,
  required List<SfPickerOption<T>> options,
  T? value,
  String title = '请选择',
  SfCascaderLayout layout = SfCascaderLayout.columns,
  bool useRootNavigator = false,
}) {
  return showSfBottomSheet<T>(
    context: context,
    useRootNavigator: useRootNavigator,
    builder: (context) => SfBottomSheet(
      child: _SfCascaderSheet<T>(
        options: options,
        title: title,
        layout: layout,
        mode: SfCascaderMode.single,
        value: value,
      ),
    ),
  );
}

Future<Set<T>?> showSfMultiCascaderSheet<T>({
  required BuildContext context,
  required List<SfPickerOption<T>> options,
  required Set<T> selectedValues,
  String title = '请选择',
  SfCascaderLayout layout = SfCascaderLayout.columns,
  SfCascaderSelectionBehavior selectionBehavior =
      SfCascaderSelectionBehavior.includeNode,
  bool useRootNavigator = false,
}) {
  return showSfBottomSheet<Set<T>>(
    context: context,
    useRootNavigator: useRootNavigator,
    builder: (context) => SfBottomSheet(
      child: _SfCascaderSheet<T>(
        options: options,
        title: title,
        layout: layout,
        mode: SfCascaderMode.multiple,
        selectedValues: selectedValues,
        selectionBehavior: selectionBehavior,
      ),
    ),
  );
}

/// Hierarchical option selection with columns, path tabs, or a guided step view.
class SfCascader<T> extends StatefulWidget {
  const SfCascader.single({
    required this.options,
    required this.onSelected,
    this.value,
    this.layout = SfCascaderLayout.columns,
    super.key,
  }) : mode = SfCascaderMode.single,
       selectedValues = const {},
       onChanged = null,
       selectionBehavior = SfCascaderSelectionBehavior.includeNode;

  const SfCascader.multiple({
    required this.options,
    required this.selectedValues,
    required this.onChanged,
    this.layout = SfCascaderLayout.columns,
    this.selectionBehavior = SfCascaderSelectionBehavior.includeNode,
    super.key,
  }) : mode = SfCascaderMode.multiple,
       value = null,
       onSelected = null;

  final List<SfPickerOption<T>> options;
  final SfCascaderMode mode;
  final SfCascaderLayout layout;
  final T? value;
  final Set<T> selectedValues;
  final ValueChanged<List<T>>? onSelected;
  final ValueChanged<Set<T>>? onChanged;
  final SfCascaderSelectionBehavior selectionBehavior;

  @override
  State<SfCascader<T>> createState() => _SfCascaderState<T>();
}

class _SfCascaderState<T> extends State<SfCascader<T>> {
  final List<SfPickerOption<T>> _path = [];
  late Set<T> _selectedValues = Set.of(widget.selectedValues);

  @override
  void initState() {
    super.initState();
    _restoreSinglePath();
  }

  List<SfPickerOption<T>> get _rootOptions => widget.options;

  List<SfPickerOption<T>> _optionsAt(int depth) {
    if (depth == 0) return _rootOptions;
    if (_path.length < depth) return const [];
    return _path[depth - 1].children;
  }

  @override
  void didUpdateWidget(covariant SfCascader<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedValues != widget.selectedValues) {
      _selectedValues = Set.of(widget.selectedValues);
    }
    if (oldWidget.value != widget.value) {
      _path.clear();
      _restoreSinglePath();
    }
    var siblings = widget.options;
    final restored = <SfPickerOption<T>>[];
    for (final previous in _path) {
      final current = siblings
          .where((option) => option.value == previous.value)
          .firstOrNull;
      if (current == null) break;
      restored.add(current);
      siblings = current.children;
    }
    _path
      ..clear()
      ..addAll(restored);
  }

  void _restoreSinglePath() {
    if (widget.mode != SfCascaderMode.single || widget.value == null) return;
    List<SfPickerOption<T>>? findPath(List<SfPickerOption<T>> options) {
      for (final option in options) {
        if (option.value == widget.value) return [option];
        final childPath = findPath(option.children);
        if (childPath != null) return [option, ...childPath];
      }
      return null;
    }

    final path = findPath(widget.options);
    if (path != null && path.length > 1) {
      _path.addAll(path.take(path.length - 1));
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight =
        MediaQuery.sizeOf(context).height *
        AppComponentTokens.selectionSheetMaxHeightFactor;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_path.isNotEmpty && widget.layout != SfCascaderLayout.tabs)
            _buildPath(context),
          Expanded(child: _buildOptions(context)),
        ],
      ),
    );
  }

  Widget _buildPath(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space8),
      child: Row(
        children: [
          SfButton(
            label: '顶层',
            style: const SfButtonStyle.borderless(),
            onPressed: () => setState(_path.clear),
          ),
          for (var index = 0; index < _path.length; index++)
            SfButton.custom(
              key: ValueKey('sf-cascader-path-$index'),
              style: const SfButtonStyle.borderless(),
              onPressed: () =>
                  setState(() => _path.removeRange(index, _path.length)),
              child: Text(
                _path[index].label,
                style: context.appTextStyles.formValue.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildOptions(BuildContext context) {
    if (widget.layout == SfCascaderLayout.columns) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final visibleStart = _path.isEmpty
              ? 0
              : constraints.maxWidth < 360
              ? _path.length
              : (_path.length - 1).clamp(0, _path.length);
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (
                var depth = visibleStart;
                depth <= _path.length;
                depth++
              ) ...[
                if (depth > visibleStart)
                  const VerticalDivider(width: AppComponentTokens.outlineWidth),
                Expanded(child: _buildColumn(context, depth)),
              ],
            ],
          );
        },
      );
    }
    if (widget.layout == SfCascaderLayout.tabs) {
      return Column(
        children: [
          _buildPath(context),
          Expanded(child: _buildColumn(context, _path.length)),
        ],
      );
    }
    return _buildColumn(context, _path.length);
  }

  Widget _buildColumn(BuildContext context, int depth) {
    final options = _optionsAt(depth);
    if (options.isEmpty) {
      return Center(
        child: Text('暂无选项', style: context.appTextStyles.listSupporting),
      );
    }
    return ListView.builder(
      key: ValueKey('sf-cascader-options-$depth'),
      itemCount: options.length,
      itemBuilder: (context, index) {
        final option = options[index];
        final active =
            _path.length > depth && _path[depth].value == option.value;
        final descendants = widget.mode == SfCascaderMode.multiple
            ? _selectableValues(option, widget.selectionBehavior).toList()
            : <T>[];
        final checkValue = _checkValue(descendants);
        final colors = Theme.of(context).colorScheme;
        return AnimatedContainer(
          key: ValueKey(
            'sf-cascader-option-$depth-${option.value?.toString() ?? option.label}',
          ),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          color: active
              ? colors.secondaryContainer.withValues(alpha: .62)
              : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppComponentTokens.controlMinHeight,
            ),
            child: Row(
              children: [
                if (widget.mode == SfCascaderMode.multiple &&
                    option.value != null)
                  SfCheckbox(
                    value: checkValue,
                    semanticLabel: option.label,
                    onChanged: descendants.isEmpty || !option.enabled
                        ? null
                        : (_) => _toggle(descendants),
                  ),
                Expanded(
                  child: InkWell(
                    onTap: () => _activate(depth, option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.space12,
                        vertical: AppSpacing.space12,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.label,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.appTextStyles.formValue,
                            ),
                          ),
                          if (option.children.isNotEmpty)
                            Icon(
                              widget.layout == SfCascaderLayout.step
                                  ? Icons.chevron_right_rounded
                                  : Icons.arrow_right_rounded,
                              color: colors.onSurfaceVariant,
                            ),
                          if (widget.mode == SfCascaderMode.single &&
                              option.value != null &&
                              option.value == widget.value)
                            Icon(Icons.check_rounded, color: colors.primary),
                          if (widget.mode == SfCascaderMode.single &&
                              option.value != null &&
                              option.children.isNotEmpty)
                            IconButton(
                              tooltip: '选择${option.label}',
                              onPressed: option.enabled
                                  ? () => _select(depth, option)
                                  : null,
                              icon: const Icon(Icons.check_rounded),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _activate(int depth, SfPickerOption<T> option) {
    if (option.children.isNotEmpty) {
      setState(() {
        _path
          ..removeRange(depth, _path.length)
          ..add(option);
      });
      return;
    }
    if (widget.mode == SfCascaderMode.single &&
        option.enabled &&
        option.value != null) {
      _select(depth, option);
    }
  }

  void _select(int depth, SfPickerOption<T> option) {
    if (!option.enabled || option.value == null) return;
    final values = <T>[
      for (final ancestor in _path.take(depth))
        if (ancestor.value != null) ancestor.value as T,
      option.value as T,
    ];
    widget.onSelected?.call(List.unmodifiable(values));
  }

  bool? _checkValue(List<T> values) {
    if (values.isEmpty) return false;
    final selected = values.where(_selectedValues.contains).length;
    if (selected == 0) return false;
    if (selected == values.length) return true;
    return null;
  }

  void _toggle(List<T> values) {
    final shouldSelect = values.any(
      (value) => !_selectedValues.contains(value),
    );
    setState(() {
      if (shouldSelect) {
        _selectedValues.addAll(values);
      } else {
        _selectedValues.removeAll(values);
      }
    });
    widget.onChanged?.call(Set.unmodifiable(_selectedValues));
  }
}

class _SfCascaderSheet<T> extends StatefulWidget {
  const _SfCascaderSheet({
    required this.options,
    required this.title,
    required this.layout,
    required this.mode,
    this.value,
    this.selectedValues = const {},
    this.selectionBehavior = SfCascaderSelectionBehavior.includeNode,
  });

  final List<SfPickerOption<T>> options;
  final String title;
  final SfCascaderLayout layout;
  final SfCascaderMode mode;
  final T? value;
  final Set<T> selectedValues;
  final SfCascaderSelectionBehavior selectionBehavior;

  @override
  State<_SfCascaderSheet<T>> createState() => _SfCascaderSheetState<T>();
}

class _SfCascaderSheetState<T> extends State<_SfCascaderSheet<T>> {
  late Set<T> _selected = Set.of(widget.selectedValues);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height:
          MediaQuery.sizeOf(context).height *
          AppComponentTokens.selectionSheetMaxHeightFactor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.space16,
              end: AppSpacing.space8,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: context.appTextStyles.subsectionTitleStrong,
                  ),
                ),
                if (widget.mode == SfCascaderMode.multiple) ...[
                  SfButton(
                    label: '全部',
                    style: const SfButtonStyle.borderless(),
                    onPressed: () => setState(() => _selected = _allValues()),
                  ),
                  SfButton(
                    label: '清除',
                    style: const SfButtonStyle.borderless(),
                    onPressed: _selected.isEmpty
                        ? null
                        : () => setState(() => _selected = <T>{}),
                  ),
                ],
              ],
            ),
          ),
          Expanded(child: _buildPicker()),
          if (widget.mode == SfCascaderMode.multiple)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space16,
                AppSpacing.space8,
                AppSpacing.space16,
                AppSpacing.space8,
              ),
              child: SfButton(
                label: '确定',
                onPressed: () =>
                    Navigator.of(context).pop(Set<T>.of(_selected)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPicker() {
    if (widget.mode == SfCascaderMode.single) {
      return SfCascader<T>.single(
        options: widget.options,
        value: widget.value,
        layout: widget.layout,
        onSelected: (path) => Navigator.of(context).pop(path.last),
      );
    }
    return SfCascader<T>.multiple(
      options: widget.options,
      layout: widget.layout,
      selectedValues: _selected,
      selectionBehavior: widget.selectionBehavior,
      onChanged: (values) => setState(() => _selected = Set.of(values)),
    );
  }

  Set<T> _allValues() => {
    for (final option in widget.options)
      ..._selectableValues(option, widget.selectionBehavior),
  };
}
