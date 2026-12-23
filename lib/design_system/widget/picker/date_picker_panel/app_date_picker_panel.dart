import 'package:flutter/material.dart';

import '../sf_date_picker.dart';

typedef AppDatePickerGranularity = SfDatePickerGranularity;
typedef AppDatePickerMode = SfDatePickerMode;

class AppDatePickerPanel extends StatelessWidget {
  const AppDatePickerPanel({
    required this.granularity,
    this.mode = AppDatePickerMode.single,
    this.initialValue,
    this.initialRange,
    this.firstDate,
    this.lastDate,
    this.onSelected,
    this.onRangeChanged,
    super.key,
  });

  final AppDatePickerGranularity granularity;
  final AppDatePickerMode mode;
  final DateTime? initialValue;
  final DateTimeRange? initialRange;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final ValueChanged<DateTime>? onSelected;
  final void Function(DateTimeRange range, bool isComplete)? onRangeChanged;

  @override
  Widget build(BuildContext context) => SfDatePicker(
    granularity: granularity,
    mode: mode,
    initialValue: initialValue,
    initialRange: initialRange,
    firstDate: firstDate,
    lastDate: lastDate,
    onSelected: onSelected,
    onRangeChanged: onRangeChanged,
  );
}
