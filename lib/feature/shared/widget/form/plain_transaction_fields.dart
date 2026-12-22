import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

import '../icon/business_icon.dart';

bool containsAccount(List<Account> accounts, String? accountId) {
  if (accountId == null) return false;
  return accounts.any((account) => account.id == accountId);
}

Account? findAccountById(String? accountId, List<Account> accounts) {
  if (accountId == null) return null;
  for (final account in accounts) {
    if (account.id == accountId) return account;
  }
  return null;
}

String? effectiveAccountId(String? selectedId, List<Account> accounts) {
  if (containsAccount(accounts, selectedId)) return selectedId;
  return accounts.isEmpty ? null : accounts.first.id;
}

Account? effectiveAccount(String? selectedId, List<Account> accounts) {
  return findAccountById(effectiveAccountId(selectedId, accounts), accounts);
}

class NotePlainFormRow extends StatelessWidget {
  const NotePlainFormRow({
    required this.controller,
    super.key,
    this.label = '备注',
    this.hintText = '请输入备注（可选）',
    this.textAlign = TextAlign.left,
    this.minHeight = AppFormTokens.rowMinHeight,
  });

  final String label;
  final TextEditingController controller;
  final String? hintText;
  final TextAlign textAlign;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SfTextField(
      label: label,
      controller: controller,
      hintText: hintText,
      maxLines: 1,
      contentAlignment: textAlign,
      minHeight: minHeight,
    );
  }
}

class DateTimePlainFormRow extends StatelessWidget {
  const DateTimePlainFormRow({
    required this.label,
    required this.dateTime,
    required this.value,
    required this.onTap,
    required this.onChanged,
    super.key,
    this.showChevron = false,
    this.valueAlignment = TextAlign.start,
    this.supportingText,
    this.minHeight = AppFormTokens.rowMinHeight,
  });

  final String label;
  final DateTime? dateTime;
  final String value;
  final SfFieldPicker<DateTime>? onTap;
  final ValueChanged<DateTime?> onChanged;
  final bool showChevron;
  final TextAlign valueAlignment;
  final String? supportingText;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    return SfSelectField<DateTime>.picker(
      label: label,
      value: dateTime,
      valueText: value,
      placeholder: value,
      onPick: onTap,
      onChanged: onChanged,
      showIndicator: showChevron,
      contentAlignment: valueAlignment,
      supportingText: supportingText,
      minHeight: minHeight,
    );
  }
}

class BillingRepaymentDayPlainFields extends StatelessWidget {
  const BillingRepaymentDayPlainFields({
    required this.billingDay,
    required this.repaymentDay,
    required this.onSelectBillingDay,
    required this.onSelectRepaymentDay,
    super.key,
  });

  final int? billingDay;
  final int? repaymentDay;
  final VoidCallback onSelectBillingDay;
  final VoidCallback onSelectRepaymentDay;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MonthlyDayPlainField(
          day: billingDay,
          label: '出账日',
          onTap: onSelectBillingDay,
        ),
        const SizedBox(height: AppSpacing.space4),
        _MonthlyDayPlainField(
          day: repaymentDay,
          label: '还款日',
          onTap: onSelectRepaymentDay,
        ),
      ],
    );
  }
}

class _MonthlyDayPlainField extends StatelessWidget {
  const _MonthlyDayPlainField({
    required this.day,
    required this.label,
    required this.onTap,
  });

  final int? day;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SfFormItem.value(
      label: label,
      value: day == null ? '请选择' : '每月 $day 日',
      valueColor: day == null ? colors.onSurfaceVariant : null,
      onTap: onTap,
    );
  }
}

class ValueWithUnitPlainFormRow<T> extends StatelessWidget {
  const ValueWithUnitPlainFormRow({
    required this.label,
    required this.controller,
    required this.unit,
    required this.unitOptions,
    required this.onUnitChanged,
    super.key,
    this.hintText,
    this.suffixText,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.onChanged,
    this.unitEnabled = true,
    this.minHeight = AppFormTokens.rowMinHeight,
  });

  final String label;
  final TextEditingController controller;
  final T unit;
  final List<SfSelectOption<T>> unitOptions;
  final ValueChanged<T> onUnitChanged;
  final String? hintText;
  final String? suffixText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final bool unitEnabled;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final valueStyle = context.appTextStyles.formValue;
    return SfTextField(
      label: label,
      minHeight: minHeight,
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      hintText: hintText,
      onChanged: onChanged,
      clearButtonMode: SfClearButtonMode.never,
      suffix: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (suffixText != null) ...[
            const SizedBox(width: AppSpacing.space4),
            Text(suffixText!, style: valueStyle),
          ],
          const SizedBox(width: AppSpacing.space8),
          SizedBox(
            width:
                AppSpacing.space32 +
                MediaQuery.textScalerOf(context).scale(AppSpacing.space20),
            child: SfSelectField<T>.menu(
              variant: SfFieldVariant.plain,
              value: unit,
              options: unitOptions,
              enabled: unitEnabled,
              showIndicator: unitEnabled,
              tooltip: '选择单位',
              onChanged: onUnitChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class AccountPlainFormRow extends StatelessWidget {
  const AccountPlainFormRow({
    required this.label,
    required this.account,
    required this.placeholder,
    super.key,
    this.selectedId,
    this.onTap,
    this.onChanged,
    this.validator,
    this.valueAlignment = TextAlign.start,
  });

  final String label;
  final Account? account;
  final String placeholder;
  final String? selectedId;
  final SfFieldPicker<String>? onTap;
  final ValueChanged<String?>? onChanged;
  final FormFieldValidator<String>? validator;
  final TextAlign valueAlignment;

  @override
  Widget build(BuildContext context) {
    return SfControlledFormField<String>(
      value: selectedId,
      onChanged: onChanged,
      validator: validator,
      builder: (context, _, errorText, fieldChanged) {
        final handleTap = onTap;
        return SfFormItem(
          label: label,
          onTap: handleTap == null ? null : () => handleTap(fieldChanged),
          errorText: errorText,
          child: Align(
            alignment: valueAlignment == TextAlign.end
                ? Alignment.centerRight
                : Alignment.centerLeft,
            child: AccountPlainValue(
              account: account,
              placeholder: placeholder,
              valueAlignment: valueAlignment,
            ),
          ),
        );
      },
    );
  }
}

class AccountPlainValue extends StatelessWidget {
  const AccountPlainValue({
    required this.account,
    required this.placeholder,
    super.key,
    this.valueAlignment = TextAlign.start,
  });

  final Account? account;
  final String placeholder;
  final TextAlign valueAlignment;

  @override
  Widget build(BuildContext context) {
    final account = this.account;
    final colors = Theme.of(context).colorScheme;
    final textAlign = valueAlignment == TextAlign.end
        ? TextAlign.right
        : TextAlign.left;
    if (account == null) {
      return Text(
        placeholder,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: textAlign,
        style: context.appTextStyles.formValue.copyWith(
          color: colors.onSurfaceVariant,
        ),
      );
    }

    return Row(
      mainAxisSize: valueAlignment == TextAlign.end
          ? MainAxisSize.min
          : MainAxisSize.max,
      mainAxisAlignment: valueAlignment == TextAlign.end
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox.square(
          dimension: AppSpacing.space20,
          child: Center(
            child: BusinessIcon(
              iconRef: account.iconKey,
              size: AppSpacing.space20,
              usage: BusinessIconUsage.account,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space8),
        Flexible(
          child: Text(
            account.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: textAlign,
            style: context.appTextStyles.formValue,
          ),
        ),
      ],
    );
  }
}
