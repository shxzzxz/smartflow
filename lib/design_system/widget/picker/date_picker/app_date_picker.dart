import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/date_picker/picker_dialog_shell.dart';
import 'package:smartflow/design_system/widget/picker/date_picker_panel/app_date_picker_panel.dart';

/// 仅选日期，点选即回传。返回的 [DateTime] 时分秒为 0。
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择日期',
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (context) => AppDatePickerDialog(
      initialDate: initialDate,
      firstYear: firstYear,
      lastYear: lastYear,
      title: title,
    ),
  );
}

class AppDatePickerDialog extends StatelessWidget {
  const AppDatePickerDialog({
    required this.initialDate,
    this.firstYear = 2000,
    this.lastYear = 2100,
    this.title = '选择日期',
    super.key,
  });

  final DateTime initialDate;
  final int firstYear;
  final int lastYear;
  final String title;

  @override
  Widget build(BuildContext context) {
    return PickerDialogShell(
      children: [
        PickerTitleBar(title: title),
        const SizedBox(height: AppSpacing.space4),
        AppDatePickerPanel(
          granularity: AppDatePickerGranularity.date,
          initialValue: initialDate,
          firstDate: DateTime(firstYear),
          lastDate: DateTime(lastYear, 12, 31),
          onSelected: (date) => Navigator.of(context).pop(date),
        ),
      ],
    );
  }
}
