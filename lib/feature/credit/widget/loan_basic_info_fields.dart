import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';
import '../../../core/time/date_label.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/widget/form/plain_transaction_fields.dart';

/// 本金和借款日期/时间；账户、放款与账单上下文由所在页面组合。
class LoanBasicInfoFields extends StatelessWidget {
  const LoanBasicInfoFields({
    required TextEditingController principalController,
    required this.borrowingDate,
    required ValueChanged<DateTime> onBorrowingDateChanged,
    this.onPrincipalChanged,
    required this.currency,
    this.selectTime = false,
    super.key,
  }) : principalController = principalController,
       onBorrowingDateChanged = onBorrowingDateChanged,
       principal = null;

  const LoanBasicInfoFields.readOnly({
    required Money principal,
    required this.borrowingDate,
    required this.currency,
    super.key,
  }) : principal = principal,
       principalController = null,
       onBorrowingDateChanged = null,
       onPrincipalChanged = null,
       selectTime = false;

  final TextEditingController? principalController;
  final Money? principal;
  final DateTime borrowingDate;
  final ValueChanged<DateTime>? onBorrowingDateChanged;
  final ValueChanged<String>? onPrincipalChanged;
  final Currency currency;
  final bool selectTime;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      if (principalController case final controller?)
        MoneyPlainFormRow(
          label: '本金',
          controller: controller,
          currency: currency,
          hintText: '请输入借款本金',
          validator: (value) =>
              validatePositiveMoneyText(value, currency: currency),
          onChanged: onPrincipalChanged,
        )
      else
        AppPlainValueRow(label: '本金', value: principal!.format()),
      if (onBorrowingDateChanged case final onChanged?)
        DateTimePlainFormRow(
          label: selectTime ? '借款时间' : '借款日期',
          dateTime: borrowingDate,
          value: selectTime
              ? formatDateTimeLabel(borrowingDate)
              : formatDateLabel(borrowingDate),
          onTap: (onSelected) async {
            final date = selectTime
                ? await showAppDateTimePicker(
                    context: context,
                    initialDateTime: borrowingDate,
                    title: '选择借款时间',
                  )
                : await showAppDatePicker(
                    context: context,
                    initialDate: borrowingDate,
                    title: '选择借款日期',
                  );
            if (context.mounted && date != null) onSelected(date);
          },
          onChanged: (date) {
            if (date != null) onChanged(date);
          },
        )
      else
        AppPlainValueRow(label: '借款日期', value: formatDateLabel(borrowingDate)),
    ],
  );
}
