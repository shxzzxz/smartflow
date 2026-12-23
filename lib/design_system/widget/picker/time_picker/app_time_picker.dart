import 'package:flutter/material.dart';

import '../../overlay/dialog/sf_dialog.dart';
import '../picker_dialog_style.dart';
import '../sf_time_picker.dart';

Future<TimeOfDay?> showAppTimePicker({
  required BuildContext context,
  required TimeOfDay initialTime,
  String title = '选择时间',
  bool useRootNavigator = true,
}) async {
  final value = await showSfTimePicker(
    context: context,
    initialTime: SfTimeValue(
      hour: initialTime.hour,
      minute: initialTime.minute,
    ),
    title: title,
    use24HourFormat: true,
    precision: SfTimePickerPrecision.minute,
    useRootNavigator: useRootNavigator,
  );
  return value == null
      ? null
      : TimeOfDay(hour: value.hour, minute: value.minute);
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
  late SfTimeValue _value = SfTimeValue(
    hour: widget.initialTime.hour,
    minute: widget.initialTime.minute,
  );

  @override
  Widget build(BuildContext context) => SfDialog(
    style: pickerDialogStyle,
    title: widget.title,
    primaryAction: SfDialogAction(
      label: '确定',
      onPressed: () => Navigator.of(
        context,
      ).pop(TimeOfDay(hour: _value.hour, minute: _value.minute)),
    ),
    secondaryAction: SfDialogAction(
      label: '取消',
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: SfTimePicker(
      value: _value,
      onChanged: (value) => setState(() => _value = value),
    ),
  );
}
