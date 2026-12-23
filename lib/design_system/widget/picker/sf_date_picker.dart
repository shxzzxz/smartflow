import 'package:flutter/material.dart';

import '../../token/spacing.dart';
import '../action/segmented_button/sf_segmented_button.dart';
import '../overlay/dialog/sf_dialog.dart';
import '../surface/surface_material/sf_surface_material.dart';
import 'date_picker_panel/sf_date_picker_calendar.dart';
import 'picker_dialog_style.dart';
import 'sf_picker.dart';
import 'sf_time_picker.dart';

export 'date_picker_panel/sf_date_picker_calendar.dart'
    show SfDatePickerGranularity, SfDatePickerMode;

enum SfDatePickerPresentation { calendar, wheel }

class SfDatePicker extends StatelessWidget {
  const SfDatePicker({
    required this.granularity,
    this.mode = SfDatePickerMode.single,
    this.initialValue,
    this.initialRange,
    this.firstDate,
    this.lastDate,
    this.onSelected,
    this.onRangeChanged,
    super.key,
  }) : presentation = SfDatePickerPresentation.calendar,
       itemExtent = 44,
       visibleItemCount = 5,
       selectionMaterial = SfSurfaceFinish.soft;

  const SfDatePicker.single({
    required this.granularity,
    this.presentation = SfDatePickerPresentation.calendar,
    this.initialValue,
    this.firstDate,
    this.lastDate,
    this.onSelected,
    this.itemExtent = 44,
    this.visibleItemCount = 5,
    this.selectionMaterial = SfSurfaceFinish.soft,
    super.key,
  }) : mode = SfDatePickerMode.single,
       initialRange = null,
       onRangeChanged = null;

  const SfDatePicker.range({
    required this.granularity,
    this.initialRange,
    this.firstDate,
    this.lastDate,
    this.onRangeChanged,
    super.key,
  }) : mode = SfDatePickerMode.range,
       presentation = SfDatePickerPresentation.calendar,
       initialValue = null,
       onSelected = null,
       itemExtent = 44,
       visibleItemCount = 5,
       selectionMaterial = SfSurfaceFinish.soft;

  final SfDatePickerGranularity granularity;
  final SfDatePickerMode mode;
  final SfDatePickerPresentation presentation;
  final DateTime? initialValue;
  final DateTimeRange? initialRange;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final ValueChanged<DateTime>? onSelected;
  final void Function(DateTimeRange range, bool isComplete)? onRangeChanged;
  final double itemExtent;
  final int visibleItemCount;
  final SfSurfaceFinish selectionMaterial;

  @override
  Widget build(BuildContext context) {
    if (presentation == SfDatePickerPresentation.wheel) {
      return _SfDateWheel(
        granularity: granularity,
        initialValue: initialValue,
        firstDate: firstDate ?? DateTime(2000),
        lastDate: lastDate ?? DateTime(2100, 12, 31),
        onSelected: onSelected,
        itemExtent: itemExtent,
        visibleItemCount: visibleItemCount,
        selectionMaterial: selectionMaterial,
      );
    }
    return SingleChildScrollView(
      primary: false,
      child: SfDatePickerCalendar(
        granularity: granularity,
        mode: mode,
        initialValue: initialValue,
        initialRange: initialRange,
        firstDate: firstDate,
        lastDate: lastDate,
        onSelected: onSelected,
        onRangeChanged: onRangeChanged,
      ),
    );
  }
}

Future<DateTime?> showSfDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  SfDatePickerGranularity granularity = SfDatePickerGranularity.date,
  SfDatePickerPresentation presentation = SfDatePickerPresentation.calendar,
  double itemExtent = 44,
  int visibleItemCount = 5,
  SfSurfaceFinish selectionMaterial = SfSurfaceFinish.soft,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择日期',
  bool useRootNavigator = true,
}) => showSfDialog<DateTime>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) {
    final first = DateTime(firstYear);
    final last = DateTime(lastYear, 12, 31);
    if (presentation == SfDatePickerPresentation.calendar) {
      return SfDialog(
        style: pickerDialogStyle,
        title: title,
        child: SfDatePicker.single(
          granularity: granularity,
          initialValue: initialDate,
          firstDate: first,
          lastDate: last,
          itemExtent: itemExtent,
          visibleItemCount: visibleItemCount,
          selectionMaterial: selectionMaterial,
          onSelected: (value) => Navigator.of(context).pop(value),
        ),
      );
    }
    var draft = _datePeriod(
      _boundedDate(initialDate, first, last),
      granularity,
    );
    return SfDialog(
      style: pickerDialogStyle,
      title: title,
      primaryAction: SfDialogAction(
        label: '确定',
        onPressed: () => Navigator.of(context).pop(draft),
      ),
      secondaryAction: SfDialogAction(
        label: '取消',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: SfDatePicker.single(
        granularity: granularity,
        presentation: presentation,
        initialValue: initialDate,
        firstDate: first,
        lastDate: last,
        itemExtent: itemExtent,
        visibleItemCount: visibleItemCount,
        selectionMaterial: selectionMaterial,
        onSelected: (value) => draft = value,
      ),
    );
  },
);

DateTime _boundedDate(DateTime value, DateTime first, DateTime last) {
  final day = DateTime(value.year, value.month, value.day);
  final start = DateTime(first.year, first.month, first.day);
  final end = DateTime(last.year, last.month, last.day);
  if (day.isBefore(start)) return start;
  if (day.isAfter(end)) return end;
  return day;
}

DateTime _datePeriod(DateTime date, SfDatePickerGranularity granularity) =>
    switch (granularity) {
      SfDatePickerGranularity.year => DateTime(date.year),
      SfDatePickerGranularity.month => DateTime(date.year, date.month),
      SfDatePickerGranularity.date => date,
    };

class _SfDateWheel extends StatefulWidget {
  const _SfDateWheel({
    required this.granularity,
    required this.initialValue,
    required this.firstDate,
    required this.lastDate,
    required this.onSelected,
    required this.itemExtent,
    required this.visibleItemCount,
    required this.selectionMaterial,
  });

  final SfDatePickerGranularity granularity;
  final DateTime? initialValue;
  final DateTime firstDate;
  final DateTime lastDate;
  final ValueChanged<DateTime>? onSelected;
  final double itemExtent;
  final int visibleItemCount;
  final SfSurfaceFinish selectionMaterial;

  @override
  State<_SfDateWheel> createState() => _SfDateWheelState();
}

class _SfDateWheelState extends State<_SfDateWheel> {
  late DateTime _date = _boundedDate(
    widget.initialValue ?? DateTime.now(),
    widget.firstDate,
    widget.lastDate,
  );
  late int _preferredDay = _date.day;

  @override
  void didUpdateWidget(covariant _SfDateWheel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _datePeriod(_date, widget.granularity)) {
      _date = _boundedDate(
        widget.initialValue ?? DateTime.now(),
        widget.firstDate,
        widget.lastDate,
      );
      _preferredDay = _date.day;
    } else {
      _date = _boundedDate(_date, widget.firstDate, widget.lastDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    final first = widget.firstDate;
    final last = widget.lastDate;
    final (year, month) = (_date.year, _date.month);
    final lastDay = DateTime(year, month + 1, 0).day;
    final hasMonth = widget.granularity != SfDatePickerGranularity.year;
    final hasDay = widget.granularity == SfDatePickerGranularity.date;
    return SfPicker<int>.columns(
      columns: [
        _column('年', year, first.year, last.year),
        if (hasMonth)
          _column(
            '月',
            month,
            year == first.year ? first.month : 1,
            year == last.year ? last.month : 12,
          ),
        if (hasDay)
          _column(
            '日',
            _date.day,
            year == first.year && month == first.month ? first.day : 1,
            year == last.year && month == last.month ? last.day : lastDay,
          ),
      ],
      itemExtent: widget.itemExtent,
      visibleItemCount: widget.visibleItemCount,
      selectionMaterial: widget.selectionMaterial,
      onChanged: widget.onSelected == null
          ? null
          : (values) {
              final nextYear = values[0]!;
              final nextMonth = hasMonth ? values[1]! : 1;
              if (hasDay && nextYear == year && nextMonth == month) {
                _preferredDay = values[2]!;
              }
              final days = DateTime(nextYear, nextMonth + 1, 0).day;
              final next = _boundedDate(
                DateTime(
                  nextYear,
                  nextMonth,
                  hasDay ? _preferredDay.clamp(1, days) : 1,
                ),
                first,
                last,
              );
              setState(() => _date = next);
              widget.onSelected!(_datePeriod(next, widget.granularity));
            },
    );
  }

  SfPickerColumn<int> _column(String label, int value, int min, int max) =>
      SfPickerColumn(
        label: label,
        value: value,
        options: [
          for (var number = min; number <= max; number++)
            SfPickerOption(value: number, label: '$number'),
        ],
      );
}

Future<DateTimeRange?> showSfDateRangePicker({
  required BuildContext context,
  required DateTimeRange initialRange,
  required DateTime firstDate,
  required DateTime lastDate,
  String title = '选择日期范围',
  bool useRootNavigator = true,
}) => showSfDialog<DateTimeRange>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) => SfDateRangePickerDialog(
    initialRange: initialRange,
    firstDate: firstDate,
    lastDate: lastDate,
    title: title,
  ),
);

class SfDateRangePickerDialog extends StatefulWidget {
  const SfDateRangePickerDialog({
    required this.initialRange,
    required this.firstDate,
    required this.lastDate,
    this.title = '选择日期范围',
    super.key,
  });

  final DateTimeRange initialRange;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  @override
  State<SfDateRangePickerDialog> createState() =>
      _SfDateRangePickerDialogState();
}

class _SfDateRangePickerDialogState extends State<SfDateRangePickerDialog> {
  late DateTimeRange _range = _clampRange(widget.initialRange);
  var _rangeComplete = true;

  DateTimeRange _clampRange(DateTimeRange range) {
    final first = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      widget.firstDate.day,
    );
    final last = DateTime(
      widget.lastDate.year,
      widget.lastDate.month,
      widget.lastDate.day,
    );
    DateTime clamp(DateTime value) {
      final date = DateTime(value.year, value.month, value.day);
      if (date.isBefore(first)) return first;
      if (date.isAfter(last)) return last;
      return date;
    }

    final start = clamp(range.start);
    final end = clamp(range.end);
    return DateTimeRange(start: start, end: end.isBefore(start) ? start : end);
  }

  @override
  Widget build(BuildContext context) => SfDialog(
    title: widget.title,
    description: _rangeComplete ? null : '请选择结束日期',
    style: pickerDialogStyle,
    primaryAction: SfDialogAction(
      label: '确定',
      onPressed: _rangeComplete
          ? () => Navigator.of(context).pop(_range)
          : null,
    ),
    secondaryAction: SfDialogAction(
      label: '取消',
      onPressed: () => Navigator.of(context).pop(),
    ),
    child: SfDatePicker.range(
      granularity: SfDatePickerGranularity.date,
      initialRange: _range,
      firstDate: widget.firstDate,
      lastDate: widget.lastDate,
      onRangeChanged: (range, isComplete) => setState(() {
        _range = range;
        _rangeComplete = isComplete;
      }),
    ),
  );
}

Future<DateTime?> showSfDateTimePicker({
  required BuildContext context,
  required DateTime initialDateTime,
  bool use24HourFormat = true,
  SfTimePickerPrecision precision = SfTimePickerPrecision.minute,
  int firstYear = 2000,
  int lastYear = 2100,
  String title = '选择日期时间',
  bool useRootNavigator = true,
}) => showSfDialog<DateTime>(
  context: context,
  useRootNavigator: useRootNavigator,
  builder: (context) => SfDateTimePickerDialog(
    initialDateTime: initialDateTime,
    use24HourFormat: use24HourFormat,
    precision: precision,
    firstYear: firstYear,
    lastYear: lastYear,
    title: title,
  ),
);

class SfDateTimePickerDialog extends StatefulWidget {
  const SfDateTimePickerDialog({
    required this.initialDateTime,
    required this.use24HourFormat,
    required this.precision,
    required this.firstYear,
    required this.lastYear,
    required this.title,
    super.key,
  });

  final DateTime initialDateTime;
  final bool use24HourFormat;
  final SfTimePickerPrecision precision;
  final int firstYear;
  final int lastYear;
  final String title;

  @override
  State<SfDateTimePickerDialog> createState() => _SfDateTimePickerDialogState();
}

enum _DateTimeSection { date, time }

class _SfDateTimePickerDialogState extends State<SfDateTimePickerDialog> {
  late final DateTime _initialDateTime = _clampDateTime(
    widget.initialDateTime,
    widget.firstYear,
    widget.lastYear,
  );
  late DateTime _date = _initialDateTime;
  late final SfTimeValue _initialTime = SfTimeValue(
    hour: _initialDateTime.hour,
    minute: _initialDateTime.minute,
    second: _initialDateTime.second,
  ).withPrecision(widget.precision);
  late SfTimeValue _time = _initialTime;
  var _section = _DateTimeSection.date;

  DateTime _result() {
    final timeUnchanged =
        _time.hour == _initialTime.hour &&
        _time.minute == _initialTime.minute &&
        _time.second == _initialTime.second;
    if (timeUnchanged &&
        _date.year == _initialDateTime.year &&
        _date.month == _initialDateTime.month &&
        _date.day == _initialDateTime.day) {
      return _initialDateTime;
    }
    final create = _initialDateTime.isUtc ? DateTime.utc : DateTime.new;
    return create(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      timeUnchanged ? _initialDateTime.minute : _time.minute,
      timeUnchanged ? _initialDateTime.second : _time.second,
      timeUnchanged ? _initialDateTime.millisecond : 0,
      timeUnchanged ? _initialDateTime.microsecond : 0,
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final compact = screen.height - padding.vertical < 670 || scale > 1.3;
    return SfDialog(
      title: widget.title,
      style: pickerDialogStyle,
      primaryAction: SfDialogAction(
        label: '确定',
        onPressed: () => Navigator.of(context).pop(_result()),
      ),
      secondaryAction: SfDialogAction(
        label: '取消',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space8,
        children: [
          if (compact)
            SfSegmentedButton<_DateTimeSection>(
              segments: const [
                SfSegment(value: _DateTimeSection.date, label: '日期'),
                SfSegment(value: _DateTimeSection.time, label: '时间'),
              ],
              layout: SfSegmentLayout.expanded,
              selected: _section,
              onChanged: (section) => setState(() => _section = section),
            ),
          if (!compact || _section == _DateTimeSection.date)
            SfDatePicker.single(
              granularity: SfDatePickerGranularity.date,
              initialValue: _date,
              firstDate: DateTime(widget.firstYear),
              lastDate: DateTime(widget.lastYear, 12, 31),
              onSelected: (date) => setState(() => _date = date),
            ),
          if (!compact || _section == _DateTimeSection.time)
            SfTimePicker(
              value: _time,
              use24HourFormat: widget.use24HourFormat,
              precision: widget.precision,
              onChanged: (time) => setState(() => _time = time),
            ),
        ],
      ),
    );
  }
}

DateTime _clampDateTime(DateTime value, int firstYear, int lastYear) {
  final create = value.isUtc ? DateTime.utc : DateTime.new;
  final first = create(firstYear);
  final last = create(lastYear, 12, 31, 23, 59, 59, 999, 999);
  if (value.isBefore(first)) return first;
  if (value.isAfter(last)) return last;
  return value;
}
