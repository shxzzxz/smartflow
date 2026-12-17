import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/widget/form_row/plain_text_form_row/app_plain_text_form_row.dart';

class AppPlainIntegerFormRow extends StatelessWidget {
  const AppPlainIntegerFormRow({
    required this.label,
    required this.controller,
    required this.hintText,
    super.key,
    this.validator,
    this.onChanged,
    this.enabled = true,
    this.requiredIndicator = false,
    this.minHeight = AppFormTokens.rowMinHeight,
  });

  final String label;
  final TextEditingController controller;
  final String hintText;
  final FormFieldValidator<String>? validator;
  final bool requiredIndicator;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return AppPlainTextFormRow(
      label: label,
      controller: controller,
      hintText: hintText,
      requiredIndicator: requiredIndicator,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      validator: validator,
      onChanged: onChanged,
      enabled: enabled,
      minHeight: minHeight,
    );
  }
}
