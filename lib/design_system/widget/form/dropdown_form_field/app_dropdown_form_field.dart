import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/widget/form/controlled_form_field/app_controlled_form_field.dart';
import 'package:smartflow/design_system/widget/form/text_form_field/app_text_form_field.dart';

class AppDropdownFormField<T> extends StatelessWidget {
  const AppDropdownFormField({
    required this.value,
    required this.items,
    required this.onChanged,
    super.key,
    this.labelText,
    this.hintText,
    this.prefixIcon,
    this.validator,
    this.enabled = true,
  });

  final T? value;
  final String? labelText;
  final String? hintText;
  final Widget? prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && onChanged != null;
    return AppControlledFormField<T>(
      value: value,
      onChanged: onChanged,
      validator: validator,
      enabled: interactive,
      builder: (context, fieldValue, errorText, fieldChanged) {
        return Focus(
          canRequestFocus: interactive,
          child: Builder(
            builder: (context) {
              return InputDecorator(
                isEmpty: fieldValue == null,
                isFocused: Focus.of(context).hasFocus,
                decoration: appFormInputDecoration(
                  context,
                  labelText: labelText,
                  hintText: hintText,
                  prefixIcon: prefixIcon,
                ).copyWith(errorText: errorText, enabled: interactive),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<T>(
                    value: fieldValue,
                    items: items,
                    onChanged: interactive ? fieldChanged : null,
                    isDense: true,
                    isExpanded: true,
                    style: context.appTextStyles.inputText,
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
