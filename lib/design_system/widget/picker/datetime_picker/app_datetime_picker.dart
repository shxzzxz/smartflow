import 'package:flutter/material.dart';

import '../sf_date_picker.dart';
import '../sf_time_picker.dart';

Future<DateTime?> showAppDateTimePicker({
  required BuildContext context,
  required DateTime initialDateTime,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择时间',
  bool useRootNavigator = true,
}) => showSfDateTimePicker(
  context: context,
  initialDateTime: initialDateTime,
  firstYear: firstYear,
  lastYear: lastYear,
  title: title,
  useRootNavigator: useRootNavigator,
);

class AppDateTimePickerDialog extends StatelessWidget {
  const AppDateTimePickerDialog({
    required this.initialDateTime,
    this.firstYear = 2000,
    this.lastYear = 2100,
    this.title = '选择时间',
    super.key,
  });

  final DateTime initialDateTime;
  final int firstYear;
  final int lastYear;
  final String title;

  @override
  Widget build(BuildContext context) => SfDateTimePickerDialog(
    initialDateTime: initialDateTime,
    use24HourFormat: true,
    precision: SfTimePickerPrecision.minute,
    firstYear: firstYear,
    lastYear: lastYear,
    title: title,
  );
}
