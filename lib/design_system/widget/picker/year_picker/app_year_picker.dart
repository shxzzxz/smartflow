import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/overlay/dialog/sf_dialog.dart';
import 'package:smartflow/design_system/widget/picker/date_picker_panel/app_date_picker_panel.dart';
import 'package:smartflow/design_system/widget/picker/picker_dialog_style.dart';

Future<int?> showAppYearPicker({
  required BuildContext context,
  required int initialYear,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择年份',
}) {
  return showSfDialog<int>(
    context: context,
    builder: (context) => AppYearPickerDialog(
      initialYear: initialYear,
      firstYear: firstYear,
      lastYear: lastYear,
      title: title,
    ),
  );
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
  Widget build(BuildContext context) {
    return SfDialog(
      style: pickerDialogStyle,
      title: title,
      child: AppDatePickerPanel(
        granularity: AppDatePickerGranularity.year,
        initialValue: DateTime(initialYear),
        firstDate: DateTime(firstYear),
        lastDate: DateTime(lastYear, 12, 31),
        onSelected: (year) => Navigator.of(context).pop(year.year),
      ),
    );
  }
}
