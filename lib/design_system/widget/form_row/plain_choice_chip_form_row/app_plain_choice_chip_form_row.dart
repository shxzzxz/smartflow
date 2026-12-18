import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/widget/form/controlled_form_field/app_controlled_form_field.dart';
import 'package:smartflow/design_system/widget/form_row/plain_form_row/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/selection/chip/sf_chip.dart';
import 'package:smartflow/design_system/widget/selection/chip_group/sf_chip_group.dart';

/// Form-row adapter for [SfChipGroup], including label and validation.
///
/// [reservedRows] keeps wrapped and single-row groups at the same height while
/// the content is within the reserved row count.
class AppPlainChoiceChipFormRow<T> extends StatelessWidget {
  const AppPlainChoiceChipFormRow({
    required this.label,
    required this.value,
    required this.options,
    super.key,
    this.onChanged,
    this.layout = SfChipLayout.wrap,
    this.size = SfChipSize.small,
    this.reservedRows = 2,
    this.supportingText,
    this.validator,
    this.requiredIndicator = false,
    this.enabled = true,
    this.autovalidateMode = AutovalidateMode.disabled,
    this.labelWidth = AppFormTokens.labelWidth,
    this.minHeight = AppFormTokens.rowMinHeight,
  }) : assert(reservedRows > 0, '至少保留一行选项');

  final String label;
  final T value;
  final List<SfChipOption<T>> options;
  final ValueChanged<T>? onChanged;
  final SfChipLayout layout;
  final SfChipSize size;
  final int reservedRows;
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
    final reservedHeight =
        size.minHeight(context) * reservedRows +
        size.spacing * (reservedRows - 1);
    final effectiveMinHeight = reservedHeight > minHeight
        ? reservedHeight
        : minHeight;
    return AppControlledFormField<T>(
      value: value,
      enabled: interactive,
      onChanged: (nextValue) {
        if (nextValue is T) onChanged?.call(nextValue);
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
          minHeight: effectiveMinHeight,
          child: SfChipGroup<T>.single(
            options: options,
            selected: fieldValue is T ? fieldValue : value,
            layout: layout,
            style: SfChipStyle(size: size),
            onChanged: interactive ? fieldChanged : null,
          ),
        );
      },
    );
  }
}
