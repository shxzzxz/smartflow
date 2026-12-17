import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/form/controlled_form_field/app_controlled_form_field.dart';
import 'package:smartflow/design_system/widget/form_row/plain_form_row/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/form_row/plain_value_row/app_plain_value_row.dart';
import 'package:smartflow/design_system/widget/menu/select_menu/app_select.dart';

class AppPlainSelectMenuFormRow<T> extends StatelessWidget {
  const AppPlainSelectMenuFormRow({
    required this.label,
    required this.value,
    required this.options,
    super.key,
    this.onChanged,
    this.tooltip,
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
  final List<AppSelectOption<T>> options;
  final ValueChanged<T>? onChanged;
  final String? tooltip;
  final String? supportingText;
  final FormFieldValidator<T>? validator;
  final bool requiredIndicator;
  final bool enabled;
  final AutovalidateMode autovalidateMode;
  final double labelWidth;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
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
        final selected = options.firstWhere(
          (option) => option.value == (fieldValue ?? value),
          orElse: () => options.first,
        );
        final trigger = AppPlainFormRow(
          label: label,
          requiredIndicator: requiredIndicator,
          supportingText: supportingText,
          errorText: errorText,
          enabled: interactive,
          labelWidth: labelWidth,
          minHeight: minHeight,
          child: Row(
            children: [
              Expanded(
                child: AppPlainValueText(
                  text: selected.label,
                  textAlign: TextAlign.right,
                ),
              ),
              const SizedBox(width: AppSpacing.space6),
              Icon(
                RemixIcons.arrow_down_s_line,
                size: AppSpacing.space20,
                color: colors.onSurfaceVariant,
              ),
            ],
          ),
        );
        if (!interactive) return trigger;
        return AppSelectMenu<T>(
          options: options,
          value: selected.value,
          onChanged: (nextValue) => fieldChanged(nextValue),
          tooltip: tooltip ?? '选择$label',
          alignment: AppSelectMenuAlignment.end,
          triggerBuilder: (context, _) => trigger,
        );
      },
    );
  }
}
