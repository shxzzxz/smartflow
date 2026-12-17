import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/form/controlled_form_field/app_controlled_form_field.dart';
import 'package:smartflow/design_system/widget/form_row/plain_form_row/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/form_row/plain_value_row/app_plain_value_row.dart';

typedef AppPlainSelectTap<T> = void Function(ValueChanged<T?> onSelected);

class AppPlainSelectFormRow<T> extends StatelessWidget {
  const AppPlainSelectFormRow({
    required this.label,
    required this.value,
    required this.placeholder,
    super.key,
    this.valueText,
    this.onTap,
    this.onChanged,
    this.validator,
    this.supportingText,
    this.requiredIndicator = false,
    this.enabled = true,
    this.showChevron = true,
    this.valueAlignment = AppPlainRowValueAlignment.start,
    this.labelWidth = AppFormTokens.labelWidth,
    this.minHeight = AppFormTokens.rowMinHeight,
    this.autovalidateMode = AutovalidateMode.disabled,
  });

  final String label;
  final T? value;
  final String placeholder;
  final String? valueText;
  final AppPlainSelectTap<T>? onTap;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;
  final String? supportingText;
  final bool requiredIndicator;
  final bool enabled;
  final bool showChevron;
  final AppPlainRowValueAlignment valueAlignment;
  final double labelWidth;
  final double minHeight;
  final AutovalidateMode autovalidateMode;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppControlledFormField<T>(
      value: value,
      onChanged: onChanged,
      enabled: enabled,
      validator: validator,
      autovalidateMode: autovalidateMode,
      builder: (context, fieldValue, errorText, fieldChanged) {
        final hasValue = fieldValue != null;
        final handleTap = onTap;
        return AppPlainFormRow(
          label: label,
          requiredIndicator: requiredIndicator,
          supportingText: supportingText,
          errorText: errorText,
          onTap: handleTap == null ? null : () => handleTap(fieldChanged),
          enabled: enabled,
          labelWidth: labelWidth,
          minHeight: minHeight,
          child: Row(
            mainAxisAlignment: valueAlignment == AppPlainRowValueAlignment.end
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            children: [
              Expanded(
                child: AppPlainValueText(
                  text: hasValue ? (valueText ?? '$fieldValue') : placeholder,
                  textAlign: valueAlignment == AppPlainRowValueAlignment.end
                      ? TextAlign.right
                      : TextAlign.left,
                  color: hasValue ? null : colors.onSurfaceVariant,
                ),
              ),
              if (showChevron) ...[
                const SizedBox(width: AppSpacing.space6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: AppSpacing.space20,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
