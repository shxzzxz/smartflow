import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/widget/form/plain_text_form_field/app_plain_text_form_field.dart';
import 'package:smartflow/design_system/widget/form_row/plain_form_row/app_plain_form_row.dart';

class AppPlainTextFormRow extends FormField<String> {
  AppPlainTextFormRow({
    required this.label,
    required this.controller,
    super.key,
    this.hintText,
    this.supportingText,
    this.suffixIcon,
    this.requiredIndicator = false,
    this.keyboardType,
    this.inputFormatters,
    super.validator,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.textAlign = TextAlign.left,
    this.readOnly = false,
    this.onTap,
    super.enabled = true,
    this.autofocus = false,
    this.focusNode,
    this.labelWidth = AppFormTokens.labelWidth,
    this.minHeight = AppFormTokens.rowMinHeight,
    super.autovalidateMode = AutovalidateMode.disabled,
  }) : super(initialValue: controller.text, builder: _buildField);

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final String? supportingText;
  final Widget? suffixIcon;
  final bool requiredIndicator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final TextAlign textAlign;
  final bool readOnly;
  final VoidCallback? onTap;
  final bool autofocus;
  final FocusNode? focusNode;
  final double labelWidth;
  final double minHeight;

  static Widget _buildField(FormFieldState<String> field) {
    final state = field as _AppPlainTextFormRowState;
    final widget = state.widget;
    final textField = TextField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      decoration: appPlainInputDecoration(
        field.context,
        hintText: widget.hintText,
      ),
      keyboardType: widget.keyboardType,
      inputFormatters: widget.inputFormatters,
      textInputAction: widget.textInputAction,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      onChanged: state.handleUserChanged,
      textAlign: widget.textAlign,
      readOnly: widget.readOnly,
      onTap: widget.onTap,
      enabled: widget.enabled,
      autofocus: widget.autofocus,
      style: field.context.appTextStyles.formValue,
    );

    return AppPlainFormRow(
      label: widget.label,
      requiredIndicator: widget.requiredIndicator,
      supportingText: widget.supportingText,
      errorText: field.errorText,
      enabled: widget.enabled,
      labelWidth: widget.labelWidth,
      minHeight: widget.minHeight,
      child: widget.suffixIcon == null
          ? textField
          : Row(
              children: [
                Expanded(child: textField),
                widget.suffixIcon!,
              ],
            ),
    );
  }

  @override
  FormFieldState<String> createState() => _AppPlainTextFormRowState();
}

class _AppPlainTextFormRowState extends FormFieldState<String> {
  @override
  AppPlainTextFormRow get widget => super.widget as AppPlainTextFormRow;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AppPlainTextFormRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller == widget.controller) return;

    oldWidget.controller.removeListener(_handleControllerChanged);
    widget.controller.addListener(_handleControllerChanged);
    setValue(widget.controller.text);
  }

  void _handleControllerChanged() {
    final text = widget.controller.text;
    if (value != text) setValue(text);
  }

  void handleUserChanged(String value) {
    didChange(value);
    widget.onChanged?.call(value);
  }

  @override
  void reset() {
    super.reset();
    final initialText = widget.initialValue ?? '';
    if (widget.controller.text == initialText) return;

    widget.controller.value = TextEditingValue(
      text: initialText,
      selection: TextSelection.collapsed(offset: initialText.length),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    super.dispose();
  }
}
