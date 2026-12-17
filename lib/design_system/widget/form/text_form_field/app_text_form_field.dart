import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';

void syncTextControllerText(TextEditingController controller, String text) {
  if (controller.text == text) return;
  controller.value = TextEditingValue(
    text: text,
    selection: TextSelection.collapsed(offset: text.length),
  );
}

class AppTextFormField extends StatelessWidget {
  const AppTextFormField({
    required this.controller,
    super.key,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.textInputAction,
    this.maxLines = 1,
    this.minLines,
    this.enabled,
    this.readOnly = false,
    this.onTap,
    this.onChanged,
    this.textAlign = TextAlign.start,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final String? labelText;
  final String? hintText;
  final Widget? prefixIcon;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final TextInputAction? textInputAction;
  final int? maxLines;
  final int? minLines;
  final bool? enabled;
  final bool readOnly;
  final VoidCallback? onTap;
  final ValueChanged<String>? onChanged;
  final TextAlign textAlign;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      decoration: appFormInputDecoration(
        context,
        labelText: labelText,
        hintText: hintText,
        prefixIcon: prefixIcon,
      ),
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      textInputAction: textInputAction,
      maxLines: maxLines,
      minLines: minLines,
      enabled: enabled,
      readOnly: readOnly,
      onTap: onTap,
      onChanged: onChanged,
      textAlign: textAlign,
      autofocus: autofocus,
      style: context.appTextStyles.inputText,
    );
  }
}

InputDecoration appFormInputDecoration(
  BuildContext context, {
  String? labelText,
  String? hintText,
  Widget? prefixIcon,
}) {
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    prefixIcon: prefixIcon,
  ).applyDefaults(Theme.of(context).inputDecorationTheme);
}
