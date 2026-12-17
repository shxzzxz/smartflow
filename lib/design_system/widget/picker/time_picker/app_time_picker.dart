import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/date_picker/picker_dialog_shell.dart';
import 'package:smartflow/design_system/widget/picker/time_picker/time_wheel_panel.dart';

/// 仅选时分。
Future<TimeOfDay?> showAppTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String title = '选择时间',
}) {
  return showDialog<TimeOfDay>(
    context: context,
    builder: (context) =>
        AppTimePickerDialog(initialTime: initialTime, title: title),
  );
}

class AppTimePickerDialog extends StatefulWidget {
  const AppTimePickerDialog({
    required this.initialTime,
    this.title = '选择时间',
    super.key,
  });

  final TimeOfDay initialTime;
  final String title;

  @override
  State<AppTimePickerDialog> createState() => _AppTimePickerDialogState();
}

class _AppTimePickerDialogState extends State<AppTimePickerDialog> {
  late int _selectedHour;
  late int _selectedMinute;
  late FixedExtentScrollController _hourController;
  late FixedExtentScrollController _minuteController;

  @override
  void initState() {
    super.initState();
    _selectedHour = widget.initialTime.hour;
    _selectedMinute = widget.initialTime.minute;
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
    return PickerDialogShell(
      footer: PickerDialogFooter(
        onCancel: () => Navigator.of(context).pop(),
        onConfirm: () => Navigator.of(
          context,
        ).pop(TimeOfDay(hour: _selectedHour, minute: _selectedMinute)),
      ),
      children: [
        PickerTitleBar(title: widget.title),
        const SizedBox(height: AppSpacing.space6),
        TimeWheelPanel(
          selectedHour: _selectedHour,
          selectedMinute: _selectedMinute,
          hourController: _hourController,
          minuteController: _minuteController,
          itemExtent: timeWheelItemExtent,
          onHourChanged: (hour) => setState(() => _selectedHour = hour),
          onMinuteChanged: (minute) => setState(() => _selectedMinute = minute),
        ),
      ],
    );
  }
}
