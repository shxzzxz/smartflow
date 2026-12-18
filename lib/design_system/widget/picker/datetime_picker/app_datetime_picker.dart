import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/overlay/dialog/sf_dialog.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/picker_dialog_style.dart';
import 'package:smartflow/design_system/widget/picker/date_picker_panel/app_date_picker_panel.dart';
import 'package:smartflow/design_system/widget/picker/time_picker/time_wheel_panel.dart';

/// 同时选日期与时分。
Future<DateTime?> showAppDateTimePicker({
  required BuildContext context,
  required DateTime initialDateTime,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择时间',
}) {
  return showSfDialog<DateTime>(
    context: context,
    builder: (context) => AppDateTimePickerDialog(
      initialDateTime: initialDateTime,
      firstYear: firstYear,
      lastYear: lastYear,
      title: title,
    ),
  );
}

class AppDateTimePickerDialog extends StatefulWidget {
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
  State<AppDateTimePickerDialog> createState() =>
      _AppDateTimePickerDialogState();
}

class _AppDateTimePickerDialogState extends State<AppDateTimePickerDialog> {
  late DateTime _selectedDate;
  late int _selectedHour;
  late int _selectedMinute;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    final initial = _clampDateTime(
      widget.initialDateTime,
      widget.firstYear,
      widget.lastYear,
    );
    _selectedDate = DateTime(initial.year, initial.month, initial.day);
    _selectedHour = initial.hour;
    _selectedMinute = initial.minute;
    _hourController = FixedExtentScrollController(
      initialItem: timeWheelInitialItem(_selectedHour, 24),
    );
    _minuteController = FixedExtentScrollController(
      initialItem: timeWheelInitialItem(_selectedMinute, 60),
    );
  }

  @override
  void dispose() {
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SfDialog(
      style: pickerDialogStyle,
      secondaryAction: SfDialogAction(
        label: '取消',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: SfDialogAction(
        label: '确定',
        onPressed: () => Navigator.of(context).pop(
          DateTime(
            _selectedDate.year,
            _selectedDate.month,
            _selectedDate.day,
            _selectedHour,
            _selectedMinute,
          ),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppDatePickerPanel(
            granularity: AppDatePickerGranularity.date,
            initialValue: _selectedDate,
            firstDate: DateTime(widget.firstYear),
            lastDate: DateTime(widget.lastYear, 12, 31),
            onSelected: (date) => setState(() => _selectedDate = date),
          ),
          const SizedBox(height: AppSpacing.space10),
          TimeWheelPanel(
            selectedHour: _selectedHour,
            selectedMinute: _selectedMinute,
            hourController: _hourController,
            minuteController: _minuteController,
            itemExtent: timeWheelItemExtent,
            onHourChanged: (hour) => setState(() => _selectedHour = hour),
            onMinuteChanged: (minute) =>
                setState(() => _selectedMinute = minute),
          ),
        ],
      ),
    );
  }
}

DateTime _clampDateTime(DateTime value, int firstYear, int lastYear) {
  final first = DateTime(firstYear);
  final last = DateTime(lastYear, 12, 31, 23, 59);
  if (value.isBefore(first)) return first;
  if (value.isAfter(last)) return last;
  return value;
}
