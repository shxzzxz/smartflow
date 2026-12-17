import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button_style.dart';
import 'package:smartflow/design_system/widget/action/segmented_button/sf_segmented_button.dart';
import 'package:smartflow/design_system/widget/form/controlled_form_field/app_controlled_form_field.dart';
import 'package:smartflow/design_system/widget/form_row/plain_form_row/app_plain_form_row.dart';

class AppPlainSegmentedFormRow<T> extends StatelessWidget {
  const AppPlainSegmentedFormRow({
    required this.label,
    required this.value,
    required this.segments,
    super.key,
    this.onChanged,
    this.supportingText,
    this.validator,
    this.requiredIndicator = false,
    this.enabled = true,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.labelWidth = AppFormTokens.labelWidth,
    this.minHeight = AppFormTokens.rowMinHeight,
  });

  final String label;
  final T value;
  final List<SfSegment<T>> segments;
  final ValueChanged<T>? onChanged;
  final String? supportingText;
  final FormFieldValidator<T>? validator;
  final bool requiredIndicator;
  final bool enabled;
  final AutovalidateMode autovalidateMode;
  final double labelWidth;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && onChanged != null;
    return AppControlledFormField<T>(
      value: value,
      enabled: interactive,
      onChanged: (nextValue) {
        if (nextValue != null) onChanged?.call(nextValue);
      },
      validator: validator,
      autovalidateMode: autovalidateMode,
      builder: (context, fieldValue, errorText, fieldChanged) {
        return AppPlainFormRow(
          label: label,
          enabled: interactive,
          requiredIndicator: requiredIndicator,
          supportingText: supportingText,
          errorText: errorText,
          labelWidth: labelWidth,
          minHeight: minHeight,
          child: Align(
            alignment: Alignment.centerLeft,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SfSegmentedButton<T>(
                segments: segments,
                selected: fieldValue ?? value,
                onChanged: interactive ? fieldChanged : null,
                style: SfButtonStyle(
                  labelStyle: context.appTextStyles.formValue,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
