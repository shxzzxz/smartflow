import 'package:flutter/material.dart';

import '../surface/surface_material/sf_surface_material.dart';
import '../overlay/dialog/sf_dialog.dart';
import 'picker_dialog_style.dart';
import 'sf_picker.dart';

enum SfTimePickerPrecision { hour, minute, second }

@immutable
class SfTimeValue {
  const SfTimeValue({required this.hour, this.minute = 0, this.second = 0})
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60),
      assert(second >= 0 && second < 60);

  final int hour;
  final int minute;
  final int second;

  SfTimeValue withPrecision(SfTimePickerPrecision precision) => SfTimeValue(
    hour: hour,
    minute: precision == SfTimePickerPrecision.hour ? 0 : minute,
    second: precision == SfTimePickerPrecision.second ? second : 0,
  );
}

class SfTimePicker extends StatelessWidget {
  const SfTimePicker({
    required this.value,
    this.onChanged,
    this.onChangeEnd,
    this.use24HourFormat = true,
    this.precision = SfTimePickerPrecision.minute,
    this.itemExtent = 44,
    this.visibleItemCount = 5,
    this.selectionMaterial = SfSurfaceFinish.soft,
    super.key,
  });

  final SfTimeValue value;
  final ValueChanged<SfTimeValue>? onChanged;
  final ValueChanged<SfTimeValue>? onChangeEnd;
  final bool use24HourFormat;
  final SfTimePickerPrecision precision;
  final double itemExtent;
  final int visibleItemCount;
  final SfSurfaceFinish selectionMaterial;

  @override
  Widget build(BuildContext context) {
    final hourValue = use24HourFormat ? value.hour : (value.hour + 11) % 12 + 1;
    final columns = <SfPickerColumn<int>>[
      _column(
        label: '时',
        value: hourValue,
        min: use24HourFormat ? 0 : 1,
        max: use24HourFormat ? 23 : 12,
        digits: use24HourFormat ? 2 : 1,
      ),
      if (precision != SfTimePickerPrecision.hour)
        _column(label: '分', value: value.minute),
      if (precision == SfTimePickerPrecision.second)
        _column(label: '秒', value: value.second),
      if (!use24HourFormat)
        SfPickerColumn(
          label: '时段',
          value: value.hour ~/ 12,
          options: const [
            SfPickerOption(value: 0, label: '上午'),
            SfPickerOption(value: 1, label: '下午'),
          ],
        ),
    ];
    SfTimeValue asTime(List<int?> selected) => SfTimeValue(
      hour: use24HourFormat
          ? selected.first!
          : selected.first! % 12 + selected.last! * 12,
      minute: precision == SfTimePickerPrecision.hour ? 0 : selected[1]!,
      second: precision == SfTimePickerPrecision.second ? selected[2]! : 0,
    );
    return SfPicker<int>.columns(
      columns: columns,
      itemExtent: itemExtent,
      visibleItemCount: visibleItemCount,
      selectionMaterial: selectionMaterial,
      onChanged: onChanged == null
          ? null
          : (selected) => onChanged!(asTime(selected)),
      onChangeEnd: onChangeEnd == null
          ? null
          : (selected) => onChangeEnd!(asTime(selected)),
    );
  }

  SfPickerColumn<int> _column({
    required String label,
    required int value,
    int min = 0,
    int max = 59,
    int digits = 2,
  }) => SfPickerColumn(
    label: label,
    value: value,
    wrapAround: true,
    options: [
      for (var number = min; number <= max; number++)
        SfPickerOption(
          value: number,
          label: number.toString().padLeft(digits, '0'),
        ),
    ],
  );
}

Future<SfTimeValue?> showSfTimePicker({
  required BuildContext context,
  required SfTimeValue initialTime,
  String title = '选择时间',
  bool use24HourFormat = true,
  SfTimePickerPrecision precision = SfTimePickerPrecision.minute,
  bool useRootNavigator = true,
}) => showSfDialog<SfTimeValue>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) => SfTimePickerDialog(
    initialTime: initialTime,
    title: title,
    use24HourFormat: use24HourFormat,
    precision: precision,
  ),
);

class SfTimePickerDialog extends StatefulWidget {
  const SfTimePickerDialog({
    required this.initialTime,
    required this.title,
    required this.use24HourFormat,
    required this.precision,
    super.key,
  });

  final SfTimeValue initialTime;
  final String title;
  final bool use24HourFormat;
  final SfTimePickerPrecision precision;

  @override
  State<SfTimePickerDialog> createState() => _SfTimePickerDialogState();
}

class _SfTimePickerDialogState extends State<SfTimePickerDialog> {
  late SfTimeValue _value = widget.initialTime.withPrecision(widget.precision);

  @override
  Widget build(BuildContext context) => SfDialog(
    title: widget.title,
    style: pickerDialogStyle,
    primaryAction: SfDialogAction(
      label: '确定',
      onPressed: () => Navigator.of(context).pop(_value),
    ),
    secondaryAction: SfDialogAction(
      label: '取消',
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: SfTimePicker(
      value: _value,
      use24HourFormat: widget.use24HourFormat,
      precision: widget.precision,
      onChanged: (value) => setState(() => _value = value),
    ),
  );
}
