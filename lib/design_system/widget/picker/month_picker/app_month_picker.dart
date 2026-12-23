import 'package:flutter/material.dart';

import '../../overlay/dialog/sf_dialog.dart';
import '../picker_dialog_style.dart';
import '../sf_date_picker.dart';

Future<DateTime?> showAppMonthPicker({
  required BuildContext context,
  required DateTime initialMonth,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择月份',
  bool useRootNavigator = true,
}) => showSfDatePicker(
  context: context,
  initialDate: initialMonth,
  granularity: SfDatePickerGranularity.month,
  firstYear: firstYear,
  lastYear: lastYear,
  title: title,
  useRootNavigator: useRootNavigator,
);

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
  Widget build(BuildContext context) => SfDialog(
    style: pickerDialogStyle,
    title: title,
    child: SfDatePicker.single(
      granularity: SfDatePickerGranularity.month,
      initialValue: initialMonth,
      firstDate: DateTime(firstYear),
      lastDate: DateTime(lastYear, 12, 31),
      onSelected: (month) => Navigator.of(context).pop(month),
    ),
  );
}
