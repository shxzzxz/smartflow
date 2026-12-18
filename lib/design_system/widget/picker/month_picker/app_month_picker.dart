import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/overlay/dialog/sf_dialog.dart';
import 'package:smartflow/design_system/widget/picker/date_picker_panel/app_date_picker_panel.dart';
import 'package:smartflow/design_system/widget/picker/picker_dialog_style.dart';

Future<DateTime?> showAppMonthPicker({
  required BuildContext context,
  required DateTime initialMonth,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择月份',
}) {
  return showSfDialog<DateTime>(
    context: context,
    builder: (context) => AppMonthPickerDialog(
      initialMonth: initialMonth,
      firstYear: firstYear,
      lastYear: lastYear,
      title: title,
    ),
  );
}

class AppMonthPickerDialog extends StatelessWidget {
  const AppMonthPickerDialog({
    required this.initialMonth,
    required this.firstYear,
    required this.lastYear,
    required this.title,
    super.key,
  });

  final DateTime initialMonth;
  final int firstYear;
  final int lastYear;
  final String title;

  @override
  Widget build(BuildContext context) {
    return SfDialog(
      style: pickerDialogStyle,
      title: title,
      child: AppDatePickerPanel(
        granularity: AppDatePickerGranularity.month,
        initialValue: initialMonth,
        firstDate: DateTime(firstYear),
        lastDate: DateTime(lastYear, 12, 31),
        onSelected: (month) => Navigator.of(context).pop(month),
      ),
    );
  }
}
