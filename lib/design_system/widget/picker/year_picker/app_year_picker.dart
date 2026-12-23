import 'package:flutter/material.dart';

import '../../overlay/dialog/sf_dialog.dart';
import '../picker_dialog_style.dart';
import '../sf_date_picker.dart';

Future<int?> showAppYearPicker({
  required BuildContext context,
  required int initialYear,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择年份',
  bool useRootNavigator = true,
}) async {
  final date = await showSfDatePicker(
    context: context,
    initialDate: DateTime(initialYear),
    granularity: SfDatePickerGranularity.year,
    firstYear: firstYear,
    lastYear: lastYear,
    title: title,
    useRootNavigator: useRootNavigator,
  );
  return date?.year;
}

class AppYearPickerDialog extends StatelessWidget {
  const AppYearPickerDialog({
    required this.initialYear,
    required this.firstYear,
    required this.lastYear,
    required this.title,
    super.key,
  });

  final int initialYear;
  final int firstYear;
  final int lastYear;
  final String title;

  @override
  Widget build(BuildContext context) => SfDialog(
    style: pickerDialogStyle,
    title: title,
    child: SfDatePicker.single(
      granularity: SfDatePickerGranularity.year,
      initialValue: DateTime(initialYear),
      firstDate: DateTime(firstYear),
      lastDate: DateTime(lastYear, 12, 31),
      onSelected: (year) => Navigator.of(context).pop(year.year),
    ),
  );
}
