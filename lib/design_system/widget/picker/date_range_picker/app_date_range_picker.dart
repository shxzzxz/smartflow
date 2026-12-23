import 'package:flutter/material.dart';

import '../sf_date_picker.dart';

Future<DateTimeRange?> showAppDateRangePicker({
  required BuildContext context,
  required DateTimeRange initialRange,
  required DateTime firstDate,
  required DateTime lastDate,
  bool useRootNavigator = true,
}) => showSfDateRangePicker(
  context: context,
  initialRange: initialRange,
  firstDate: firstDate,
  lastDate: lastDate,
  useRootNavigator: useRootNavigator,
);

typedef AppDateRangePickerDialog = SfDateRangePickerDialog;
