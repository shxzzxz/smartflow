import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../overlay/dialog/sf_dialog.dart';
import 'picker_dialog_style.dart';
import '../../theme/app_text_styles.dart';
import '../../token/component.dart';
import '../../token/motion.dart';
import '../../token/radius.dart';
import '../../token/spacing.dart';
import '../surface/surface_material/sf_surface_material.dart';

enum SfPickerMode { single, number, columns, linked }

int _numberOnStep(int value, int min, int max, int step) {
  final index = ((value.clamp(min, max) - min) / step).round();
  return min + index.clamp(0, (max - min) ~/ step) * step;
}

@immutable
class SfPickerOption<T> {
  const SfPickerOption({
    required this.value,
    required this.label,
    this.children = const [],
    this.enabled = true,
  });

  final T? value;
  final String label;
  final List<SfPickerOption<T>> children;
  final bool enabled;
}

@immutable
class SfPickerColumn<T> {
  const SfPickerColumn({
    required this.options,
    required this.value,
    this.label,
    this.wrapAround = false,
  });

  final List<SfPickerOption<T>> options;
  final T? value;
  final String? label;
  final bool wrapAround;
}

class SfPicker<T> extends StatefulWidget {
  const SfPicker.single({
    required List<SfPickerOption<T>> options,
    required T? value,
    required ValueChanged<T>? onChanged,
    ValueChanged<T>? onChangeEnd,
    this.itemExtent = 44,
    this.visibleItemCount = 5,
    this.selectionMaterial = SfSurfaceFinish.soft,
    this.wrapAround = false,
    super.key,
  }) : mode = SfPickerMode.single,
       columns = null,
       selectedValues = null,
       onValuesChanged = null,
       onValuesChangeEnd = null,
       optionsBuilder = null,
       columnCount = 1,
       _singleOptions = options,
       _singleValue = value,
       _singleChanged = onChanged,
       _singleChangeEnd = onChangeEnd,
       _numberValue = null,
       _numberMin = null,
       _numberMax = null,
       _numberStep = null,
       _numberLabelBuilder = null;

  const SfPicker.number({
    required T value,
    required int min,
    required int max,
    ValueChanged<T>? onChanged,
    ValueChanged<T>? onChangeEnd,
    int step = 1,
    String Function(int value)? labelBuilder,
    this.itemExtent = 44,
    this.visibleItemCount = 5,
    this.selectionMaterial = SfSurfaceFinish.soft,
    this.wrapAround = false,
    super.key,
  }) : assert(min <= max),
       assert(step > 0),
       mode = SfPickerMode.number,
       columns = null,
       selectedValues = null,
       onValuesChanged = null,
       onValuesChangeEnd = null,
       optionsBuilder = null,
       columnCount = 1,
       _singleOptions = const [],
       _singleValue = null,
       _singleChanged = onChanged,
       _singleChangeEnd = onChangeEnd,
       _numberValue = value,
       _numberMin = min,
       _numberMax = max,
       _numberStep = step,
       _numberLabelBuilder = labelBuilder;

  const SfPicker.columns({
    required List<SfPickerColumn<T>> columns,
    required ValueChanged<List<T?>>? onChanged,
    ValueChanged<List<T?>>? onChangeEnd,
    this.itemExtent = 44,
    this.visibleItemCount = 5,
    this.selectionMaterial = SfSurfaceFinish.soft,
    this.wrapAround = false,
    super.key,
  }) : mode = SfPickerMode.columns,
       columns = columns,
       selectedValues = null,
       onValuesChanged = onChanged,
       onValuesChangeEnd = onChangeEnd,
       optionsBuilder = null,
       columnCount = columns.length,
       _singleOptions = const [],
       _singleValue = null,
       _singleChanged = null,
       _singleChangeEnd = null,
       _numberValue = null,
       _numberMin = null,
       _numberMax = null,
       _numberStep = null,
       _numberLabelBuilder = null;

  const SfPicker.linked({
    required this.columnCount,
    required List<SfPickerOption<T>> Function(
      List<T?> selectedValues,
      int columnIndex,
    )
    optionsBuilder,
    required List<T?> selectedValues,
    required ValueChanged<List<T?>>? onChanged,
    ValueChanged<List<T?>>? onChangeEnd,
    this.itemExtent = 44,
    this.visibleItemCount = 5,
    this.selectionMaterial = SfSurfaceFinish.soft,
    this.wrapAround = false,
    super.key,
  }) : assert(columnCount > 0),
       mode = SfPickerMode.linked,
       columns = null,
       selectedValues = selectedValues,
       onValuesChanged = onChanged,
       onValuesChangeEnd = onChangeEnd,
       optionsBuilder = optionsBuilder,
       _singleOptions = const [],
       _singleValue = null,
       _singleChanged = null,
       _singleChangeEnd = null,
       _numberValue = null,
       _numberMin = null,
       _numberMax = null,
       _numberStep = null,
       _numberLabelBuilder = null;

  final SfPickerMode mode;
  final List<SfPickerColumn<T>>? columns;
  final List<T?>? selectedValues;
  final ValueChanged<List<T?>>? onValuesChanged;
  final ValueChanged<List<T?>>? onValuesChangeEnd;
  final List<SfPickerOption<T>> Function(
    List<T?> selectedValues,
    int columnIndex,
  )?
  optionsBuilder;
  final int columnCount;
  final double itemExtent;
  final int visibleItemCount;
  final SfSurfaceFinish selectionMaterial;
  final bool wrapAround;
  final List<SfPickerOption<T>> _singleOptions;
  final T? _singleValue;
  final ValueChanged<T>? _singleChanged;
  final ValueChanged<T>? _singleChangeEnd;
  final T? _numberValue;
  final int? _numberMin;
  final int? _numberMax;
  final int? _numberStep;
  final String Function(int value)? _numberLabelBuilder;

  @override
  State<SfPicker<T>> createState() => _SfPickerState<T>();
}

class _SfPickerState<T> extends State<SfPicker<T>> {
  late List<T?> _values;
  late List<T?> _settledValues;
  late List<FixedExtentScrollController> _controllers;

  bool get _editable =>
      widget._singleChanged != null ||
      widget._singleChangeEnd != null ||
      widget.onValuesChanged != null ||
      widget.onValuesChangeEnd != null;

  @override
  void initState() {
    super.initState();
    _values = _initialValues();
    _settledValues = List.of(_values);
    _controllers = _makeControllers();
  }

  @override
  void didUpdateWidget(covariant SfPicker<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextValues = _initialValues();
    if (oldWidget.mode != widget.mode ||
        oldWidget.columnCount != widget.columnCount) {
      _values = nextValues;
      _settledValues = List.of(_values);
      _replaceControllers();
      return;
    }
    final oldInputs = _providedValues(oldWidget);
    final inputs = _providedValues(widget);
    for (var column = 0; column < _values.length; column++) {
      final options = _optionsAt(column);
      final controller = _controllers[column];
      final current = controller.hasClients
          ? controller.selectedItem
          : controller.initialItem;
      final next = _availableValue(
        options,
        oldInputs[column] == inputs[column] ? _values[column] : inputs[column],
      );
      final moved = _values[column] != next;
      if (moved) {
        _values[column] = next;
        _settledValues[column] = next;
      }
      final nextIndex = _selectedIndex(column);
      final wrap = _wraps(column, options);
      final isScrolling =
          controller.hasClients &&
          controller.position.isScrollingNotifier.value;
      if ((moved || !isScrolling || !_editable) &&
          (wrap ? current % options.length : current) != nextIndex) {
        _replaceController(column, nextIndex);
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final options = [
      for (var column = 0; column < widget.columnCount; column++)
        _optionsAt(column),
    ];
    final columns = [
      for (var column = 0; column < options.length; column++)
        if (options[column].isNotEmpty) column,
    ];
    if (columns.isEmpty) return const SizedBox.shrink();
    final textStyle = context.appTextStyles.detailValue;
    final textHeight = MediaQuery.textScalerOf(
      context,
    ).scale(textStyle.fontSize ?? 16);
    final extent = math.max(widget.itemExtent, textHeight * 1.4);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (columns.any((column) => _labelAt(column) != null))
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space4),
            child: Row(
              children: [
                for (final column in columns)
                  Expanded(
                    child: Text(
                      _labelAt(column) ?? '',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appTextStyles.listSupporting,
                    ),
                  ),
              ],
            ),
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final requested = extent * widget.visibleItemCount;
            final compact = MediaQuery.sizeOf(context).height < requested * 2.5;
            return _pickerSurface(
              context,
              height: math.min(
                compact ? extent * 3 : requested,
                constraints.maxHeight,
              ),
              extent: extent,
              children: [
                for (final column in columns)
                  Expanded(
                    child: _buildWheel(
                      context,
                      column,
                      options[column],
                      extent,
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _pickerSurface(
    BuildContext context, {
    required double height,
    required double extent,
    required List<Widget> children,
  }) {
    final colors = Theme.of(context).colorScheme;
    final contrast = MediaQuery.highContrastOf(context);
    final material = widget.selectionMaterial.resolve(
      context,
      automatic: SfSurfaceFinish.soft,
    );
    final bandHeight = math.min(extent, height);
    final edge = Container(
      height: AppComponentTokens.outlineWidth,
      decoration: BoxDecoration(
        color: contrast ? colors.primary : null,
        gradient: contrast
            ? null
            : LinearGradient(
                colors: [
                  Colors.transparent,
                  colors.primary.withValues(alpha: .42),
                  Colors.transparent,
                ],
              ),
      ),
    );
    return SizedBox(
      height: height,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space4),
            child: SfSurfaceLayer(
              material: material,
              backdrop: material.supportsBlur,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.radiusXl),
              ),
              color: colors.primaryContainer,
              child: SizedBox(height: bandHeight, width: double.infinity),
            ),
          ),
          if (bandHeight >= 2 * AppComponentTokens.outlineWidth)
            Positioned(
              left: AppSpacing.space16,
              right: AppSpacing.space16,
              top: (height - bandHeight) / 2,
              height: bandHeight,
              child: IgnorePointer(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [edge, edge],
                ),
              ),
            ),
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (bounds) {
              final gradient = contrast || height <= extent
                  ? const LinearGradient(colors: [Colors.white, Colors.white])
                  : const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.white,
                        Colors.white,
                        Colors.transparent,
                      ],
                      stops: [0, .26, .74, 1],
                    );
              return gradient.createShader(bounds);
            },
            child: Row(children: children),
          ),
        ],
      ),
    );
  }

  Widget _buildWheel(
    BuildContext context,
    int column,
    List<SfPickerOption<T>> options,
    double extent,
  ) {
    final colors = Theme.of(context).colorScheme;
    final controller = _controllers[column];
    final wrap = _wraps(column, options);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final contrast = MediaQuery.highContrastOf(context);
    final editable = _editable && options.where(_isSelectable).length > 1;
    Widget buildItem(SfPickerOption<T> option) {
      final selected = option.value != null && option.value == _values[column];
      return Center(
        child: AnimatedScale(
          duration: reduce ? Duration.zero : AppMotion.durationFast,
          curve: AppMotion.dialogDecelerate,
          scale: selected ? 1.08 : .94,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space8),
            child: AnimatedDefaultTextStyle(
              duration: reduce ? Duration.zero : AppMotion.durationFast,
              curve: AppMotion.dialogDecelerate,
              style: context.appTextStyles.detailValue.copyWith(
                color: selected
                    ? colors.onPrimaryContainer
                    : _isSelectable(option)
                    ? colors.onSurfaceVariant
                    : colors.onSurface.withValues(alpha: .38),
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
              ),
              child: Text(
                option.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      );
    }

    return NotificationListener<ScrollEndNotification>(
      onNotification: (notification) {
        if (notification.depth == 0 && editable) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _finishScroll(column, controller);
          });
        }
        return false;
      },
      child: ListWheelScrollView.useDelegate(
        key: ObjectKey(controller),
        controller: controller,
        itemExtent: extent,
        physics: editable
            ? const FixedExtentScrollPhysics()
            : const NeverScrollableScrollPhysics(),
        diameterRatio: reduce ? 10 : 2.2,
        perspective: reduce ? 0.0001 : .002,
        squeeze: 1.08,
        useMagnifier: false,
        magnification: 1,
        overAndUnderCenterOpacity: contrast ? 1 : .8,
        onSelectedItemChanged: editable
            ? (index) => _select(column, index)
            : null,
        childDelegate: wrap
            ? ListWheelChildLoopingListDelegate(
                children: options.map(buildItem).toList(),
              )
            : ListWheelChildBuilderDelegate(
                childCount: options.length,
                builder: (_, index) => buildItem(options[index]),
              ),
      ),
    );
  }

  bool _isSelectable(SfPickerOption<T> option) =>
      option.enabled && option.value != null;

  bool _wraps(int column, List<SfPickerOption<T>> options) =>
      (widget.wrapAround || (widget.columns?[column].wrapAround ?? false)) &&
      options.length > 1 &&
      options.every(_isSelectable);

  void _finishScroll(int column, FixedExtentScrollController controller) {
    if (!mounted ||
        !_editable ||
        column >= _controllers.length ||
        _controllers[column] != controller ||
        !controller.hasClients ||
        controller.position.isScrollingNotifier.value) {
      return;
    }
    final options = _optionsAt(column);
    if (options.isEmpty) return;
    final index = controller.selectedItem;
    final normalized = _wraps(column, options) ? index % options.length : index;
    if (normalized < 0 || normalized >= options.length) return;
    if (!_isSelectable(options[normalized])) {
      int? target;
      for (var i = 0; i < options.length; i++) {
        if (!_isSelectable(options[i])) continue;
        if (target == null ||
            (i - index).abs() < (target - index).abs() ||
            ((i - index).abs() == (target - index).abs() &&
                options[i].value == _values[column])) {
          target = i;
        }
      }
      if (target == null) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpToItem(target);
      } else {
        controller.animateToItem(
          target,
          duration: AppMotion.formExit,
          curve: AppMotion.curveDecelerate,
        );
      }
      return;
    }
    if (_controllers.any(
          (controller) =>
              controller.hasClients &&
              controller.position.isScrollingNotifier.value,
        ) ||
        _sameValues(_settledValues, _values)) {
      return;
    }
    _settledValues = List.of(_values);
    HapticFeedback.selectionClick();
    if (widget.columnCount == 1 &&
        (widget.mode == SfPickerMode.single ||
            widget.mode == SfPickerMode.number)) {
      if (_values.first case final value?) widget._singleChangeEnd?.call(value);
    } else {
      widget.onValuesChangeEnd?.call(List.unmodifiable(_values));
    }
  }

  void _select(int column, int optionIndex) {
    final options = _optionsAt(column);
    if (optionIndex < 0 || optionIndex >= options.length) return;
    final option = options[optionIndex];
    final value = option.value;
    if (!option.enabled || value == null) return;
    if (_values[column] == value) return;

    setState(() {
      _values[column] = value;
      if (widget.mode == SfPickerMode.linked) {
        for (var index = column + 1; index < _values.length; index++) {
          final available = _optionsAt(index);
          final previous = _values[index];
          _values[index] = _availableValue(available, null);
          final controller = _controllers[index];
          if (previous != _values[index] ||
              (controller.hasClients &&
                  controller.selectedItem != _selectedIndex(index))) {
            _replaceController(index, _selectedIndex(index));
          }
        }
      }
    });
    if (widget.mode == SfPickerMode.single ||
        widget.mode == SfPickerMode.number) {
      widget._singleChanged?.call(value);
    } else {
      widget.onValuesChanged?.call(List<T?>.unmodifiable(_values));
    }
  }

  List<T?> _providedValues(SfPicker<T> picker) => switch (picker.mode) {
    SfPickerMode.single => [picker._singleValue],
    SfPickerMode.number => [picker._numberValue],
    SfPickerMode.columns => [
      for (final column in picker.columns!) column.value,
    ],
    SfPickerMode.linked => List.generate(
      picker.columnCount,
      (index) => index < picker.selectedValues!.length
          ? picker.selectedValues![index]
          : null,
    ),
  };

  List<T?> _initialValues() {
    if (widget.mode == SfPickerMode.single) {
      return [_availableValue(widget._singleOptions, widget._singleValue)];
    }
    if (widget.mode == SfPickerMode.number) {
      return [
        _numberOnStep(
              widget._numberValue as int,
              widget._numberMin!,
              widget._numberMax!,
              widget._numberStep!,
            )
            as T,
      ];
    }
    final values = _providedValues(widget);
    for (var index = 0; index < values.length; index++) {
      values[index] = _availableValue(
        _optionsAt(index, values: values),
        values[index],
      );
    }
    return values;
  }

  T? _availableValue(List<SfPickerOption<T>> options, T? candidate) {
    final available = options.where(_isSelectable);
    if (candidate != null &&
        available.any((option) => option.value == candidate)) {
      return candidate;
    }
    return available.firstOrNull?.value;
  }

  List<FixedExtentScrollController> _makeControllers() => [
    for (var index = 0; index < widget.columnCount; index++)
      FixedExtentScrollController(
        initialItem: _selectedIndex(index),
        keepScrollOffset: false,
      ),
  ];

  void _replaceControllers() {
    final previous = _controllers;
    _controllers = _makeControllers();
    for (final controller in previous) {
      controller.dispose();
    }
  }

  void _replaceController(int column, int index) {
    final previous = _controllers[column];
    _controllers[column] = FixedExtentScrollController(
      initialItem: index,
      keepScrollOffset: false,
    );
    previous.dispose();
  }

  int _selectedIndex(int column) {
    final options = _optionsAt(column);
    final index = options.indexWhere(
      (option) => option.value == _values[column],
    );
    return index < 0 ? 0 : index;
  }

  List<SfPickerOption<T>> _optionsAt(int column, {List<T?>? values}) {
    if (widget.mode == SfPickerMode.single) return widget._singleOptions;
    if (widget.mode == SfPickerMode.number) {
      final min = widget._numberMin!;
      final max = widget._numberMax!;
      final step = widget._numberStep!;
      return [
        for (var value = min; value <= max; value += step)
          SfPickerOption<T>(
            value: value as T,
            label: widget._numberLabelBuilder?.call(value) ?? '$value',
          ),
      ];
    }
    if (widget.mode == SfPickerMode.columns) {
      return widget.columns![column].options;
    }
    return widget.optionsBuilder!(values ?? _values, column);
  }

  String? _labelAt(int column) => widget.mode == SfPickerMode.columns
      ? widget.columns![column].label
      : null;

  bool _sameValues(List<T?> first, List<T?> second) {
    if (first.length != second.length) return false;
    for (var index = 0; index < first.length; index++) {
      if (first[index] != second[index]) return false;
    }
    return true;
  }
}

Future<int?> showSfNumberPicker({
  required BuildContext context,
  required int value,
  required int min,
  required int max,
  int step = 1,
  String title = '请选择',
  String Function(int value)? labelBuilder,
  bool useRootNavigator = true,
}) => showSfDialog<int>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) => _SfNumberPickerDialog(
    value: value,
    min: min,
    max: max,
    step: step,
    title: title,
    labelBuilder: labelBuilder,
  ),
);

class _SfNumberPickerDialog extends StatefulWidget {
  const _SfNumberPickerDialog({
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.title,
    required this.labelBuilder,
  });

  final int value;
  final int min;
  final int max;
  final int step;
  final String title;
  final String Function(int value)? labelBuilder;

  @override
  State<_SfNumberPickerDialog> createState() => _SfNumberPickerDialogState();
}

class _SfNumberPickerDialogState extends State<_SfNumberPickerDialog> {
  late int _value = _numberOnStep(
    widget.value,
    widget.min,
    widget.max,
    widget.step,
  );

  @override
  Widget build(BuildContext context) => SfDialog(
    title: widget.title,
    style: pickerDialogStyle,
    primaryAction: SfDialogAction(
      label: '确定',
      onPressed: () => Navigator.of(context).pop(_value),
    ),
    secondaryAction: SfDialogAction(
      label: '取消',
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: SfPicker<int>.number(
      value: _value,
      min: widget.min,
      max: widget.max,
      step: widget.step,
      labelBuilder: widget.labelBuilder,
      onChanged: (value) => setState(() => _value = value),
    ),
  );
}
