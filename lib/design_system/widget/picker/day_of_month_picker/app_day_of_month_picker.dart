import 'package:flutter/material.dart';

import '../../overlay/dialog/sf_dialog.dart';
import '../picker_dialog_style.dart';
import '../sf_picker.dart';

Future<int?> showAppDayOfMonthPicker({
  required BuildContext context,
  required int? selectedDay,
  String title = '选择日期',
  int maxDay = 31,
  bool useRootNavigator = true,
}) async {
  final picked = await showSfNumberPicker(
    context: context,
    title: title,
    value: selectedDay ?? 0,
    min: 0,
    max: maxDay,
    labelBuilder: (day) => day == 0 ? '不设置' : '$day日',
    useRootNavigator: useRootNavigator,
  );
  if (picked == null) return selectedDay;
  return picked == 0 ? null : picked;
}

class AppDayOfMonthPickerDialog extends StatefulWidget {
  const AppDayOfMonthPickerDialog({
    required this.selectedDay,
    required this.title,
    this.maxDay = 31,
    super.key,
  });

  final int? selectedDay;
  final String title;
  final int maxDay;

  @override
  State<AppDayOfMonthPickerDialog> createState() =>
      _AppDayOfMonthPickerDialogState();
}

class _AppDayOfMonthPickerDialogState extends State<AppDayOfMonthPickerDialog> {
  late int _selected = (widget.selectedDay ?? 0).clamp(0, widget.maxDay);

  @override
  Widget build(BuildContext context) => SfDialog(
    style: pickerDialogStyle,
    title: widget.title,
    primaryAction: SfDialogAction(
      label: '确定',
      onPressed: () => Navigator.of(context).pop(_selected),
    ),
    secondaryAction: SfDialogAction(
      label: '取消',
      onPressed: () => Navigator.of(context).pop(),
    ),
    neutralAction: SfDialogAction(
      label: '不设置',
      onPressed: () => Navigator.of(context).pop(0),
    ),
    child: SfPicker<int>.number(
      value: _selected,
      min: 0,
      max: widget.maxDay,
      labelBuilder: (day) => day == 0 ? '不设置' : '$day日',
      onChanged: (day) => setState(() => _selected = day),
    ),
  );
}
