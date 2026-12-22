import 'package:flutter/material.dart';

typedef SfControlledFormFieldBuilder<T> =
    Widget Function(
      BuildContext context,
      T? value,
      String? errorText,
      ValueChanged<T?> onChanged,
    );

/// 外部更新只同步值。重置时向调用方回传首次挂载的值。
class SfControlledFormField<T> extends FormField<T> {
  SfControlledFormField({
    required this.value,
    required SfControlledFormFieldBuilder<T> builder,
    super.key,
    this.onChanged,
    super.validator,
    super.onSaved,
    super.forceErrorText,
    super.enabled = true,
    super.autovalidateMode = AutovalidateMode.disabled,
  }) : super(
         initialValue: value,
         builder: (field) {
           final state = field as _SfControlledFormFieldState<T>;
           return builder(
             field.context,
             field.value,
             field.errorText,
             state._handleChanged,
           );
         },
       );

  final T? value;
  final ValueChanged<T?>? onChanged;

  @override
  FormFieldState<T> createState() => _SfControlledFormFieldState<T>();
}

class _SfControlledFormFieldState<T> extends FormFieldState<T> {
  late final T? _resetValue;

  @override
  SfControlledFormField<T> get widget =>
      super.widget as SfControlledFormField<T>;

  @override
  void initState() {
    super.initState();
    _resetValue = widget.value;
  }

  @override
  void didUpdateWidget(covariant SfControlledFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != value) setValue(widget.value);
  }

  void _handleChanged(T? nextValue) {
    if (!mounted || !widget.enabled || nextValue == value) return;
    didChange(nextValue);
    widget.onChanged?.call(nextValue);
  }

  @override
  void reset() {
    super.reset();
    if (value != _resetValue) setValue(_resetValue);
    widget.onChanged?.call(_resetValue);
  }
}
