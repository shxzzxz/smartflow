import 'package:flutter/material.dart';

import '../../overlay/dialog/sf_dialog.dart';
import '../picker_dialog_style.dart';
import '../sf_date_picker.dart';

Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择日期',
  bool useRootNavigator = true,
}) => showSfDatePicker(
  context: context,
  initialDate: initialDate,
  firstYear: firstYear,
  lastYear: lastYear,
  title: title,
  useRootNavigator: useRootNavigator,
);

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
  Widget build(BuildContext context) => SfDialog(
    style: pickerDialogStyle,
    title: title,
    child: SfDatePicker.single(
      granularity: SfDatePickerGranularity.date,
      initialValue: initialDate,
      firstDate: DateTime(firstYear),
      lastDate: DateTime(lastYear, 12, 31),
      onSelected: (date) => Navigator.of(context).pop(date),
    ),
  );
}
