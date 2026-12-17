import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';

class AppPlainTextFormField extends StatelessWidget {
  const AppPlainTextFormField({
    required this.controller,
    super.key,
    this.hintText,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.onFieldSubmitted,
    this.onSaved,
    this.textAlign = TextAlign.left,
    this.readOnly = false,
    this.onTap,
    this.enabled,
    this.autofocus = false,
    this.focusNode,
    this.showCursor,
    this.style,
  });

  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final FormFieldSetter<String>? onSaved;
  final TextAlign textAlign;
  final bool readOnly;
  final VoidCallback? onTap;
  final bool? enabled;
  final bool autofocus;
  final FocusNode? focusNode;
  final bool? showCursor;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: appPlainInputDecoration(context, hintText: hintText),
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      textInputAction: textInputAction,
      maxLines: maxLines,
      minLines: minLines,
      onChanged: onChanged,
      onFieldSubmitted: onFieldSubmitted,
      onSaved: onSaved,
      textAlign: textAlign,
      readOnly: readOnly,
      onTap: onTap,
      enabled: enabled,
      autofocus: autofocus,
      focusNode: focusNode,
      showCursor: showCursor,
      style: style ?? context.appTextStyles.formValue,
    );
  }
}

InputDecoration appPlainInputDecoration(
  BuildContext context, {
  String? hintText,
}) {
  final colors = Theme.of(context).colorScheme;
  return InputDecoration(
    hintText: hintText,
    hintStyle: context.appTextStyles.formValue.copyWith(
      color: colors.onSurfaceVariant,
    ),
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    isDense: true,
    contentPadding: EdgeInsets.zero,
  );
}
