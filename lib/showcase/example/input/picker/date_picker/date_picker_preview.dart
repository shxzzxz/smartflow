import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

enum _DateDemoMode { single, range }

class DatePickerPlayground extends StatefulWidget {
  const DatePickerPlayground({super.key});

  @override
  State<DatePickerPlayground> createState() => _DatePickerPlaygroundState();
}

class _DatePickerPlaygroundState extends State<DatePickerPlayground> {
  var _mode = _DateDemoMode.single;
  var _granularity = SfDatePickerGranularity.date;
  var _presentation = SfDatePickerPresentation.calendar;
  DateTime _date = DateTime(2026, 5, 20);
  DateTimeRange _range = DateTimeRange(
    start: DateTime(2026, 5, 1),
    end: DateTime(2026, 5, 20),
  );
  DateTime _dateTime = DateTime(2026, 5, 20, 9, 30);

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(onPressed: _open, child: const Text('选择日期')),
        Text(
          _mode == _DateDemoMode.single
              ? _date.toIso8601String().split('T').first
              : '${_range.start.toIso8601String().split('T').first} – '
                    '${_range.end.toIso8601String().split('T').first}',
          style: context.appTextStyles.formValueEmphasis,
        ),
        TextButton(
          onPressed: _pickDateTime,
          child: Text('日期时间：${_dateTime.toString()}'),
        ),
      ],
    ),
    controls: [
      ShowcaseChoice<_DateDemoMode>(
        label: '选择范围',
        property: 'mode',
        value: _mode,
        options: const {
          _DateDemoMode.single: '单选',
          _DateDemoMode.range: '日期范围',
        },
        onChanged: (value) => setState(() => _mode = value),
      ),
      if (_mode == _DateDemoMode.single) ...[
        ShowcaseChoice<SfDatePickerGranularity>(
          label: '精度',
          property: 'granularity',
          value: _granularity,
          options: const {
            SfDatePickerGranularity.year: '年',
            SfDatePickerGranularity.month: '月',
            SfDatePickerGranularity.date: '日',
          },
          onChanged: (value) => setState(() => _granularity = value),
        ),
        if (_granularity == SfDatePickerGranularity.date)
          ShowcaseChoice<SfDatePickerPresentation>(
            label: '呈现方式',
            property: 'presentation',
            value: _presentation,
            options: const {
              SfDatePickerPresentation.calendar: '日历',
              SfDatePickerPresentation.wheel: '滚轮',
            },
            onChanged: (value) => setState(() => _presentation = value),
          ),
      ],
    ],
  );

  Future<void> _open() async {
    if (_mode == _DateDemoMode.range) {
      final range = await showSfDateRangePicker(
        context: context,
        initialRange: _range,
        firstDate: DateTime(2025),
        lastDate: DateTime(2027, 12, 31),
        useRootNavigator: false,
      );
      if (range != null && mounted) setState(() => _range = range);
      return;
    }
    final date = await showSfDatePicker(
      context: context,
      initialDate: _date,
      granularity: _granularity,
      presentation: _presentation,
      useRootNavigator: false,
    );
    if (date != null && mounted) setState(() => _date = date);
  }

  Future<void> _pickDateTime() async {
    final value = await showSfDateTimePicker(
      context: context,
      initialDateTime: _dateTime,
      useRootNavigator: false,
    );
    if (value != null && mounted) setState(() => _dateTime = value);
  }
}

class DatePickerPreview extends StatefulWidget {
  const DatePickerPreview({super.key});

  @override
  State<DatePickerPreview> createState() => _DatePickerPreviewState();
}

class _DatePickerPreviewState extends State<DatePickerPreview> {
  DateTime _date = DateTime(2026, 1, 31);
  DateTime _dateTime = DateTime(2026, 5, 20, 9, 30);
  DateTimeRange _range = DateTimeRange(
    start: DateTime(2026, 12, 28),
    end: DateTime(2027, 1, 5),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      OutlinedButton(
        onPressed: () async {
          final value = await showSfDatePicker(
            context: context,
            initialDate: _date,
            useRootNavigator: false,
          );
          if (value != null && mounted) setState(() => _date = value);
        },
        child: const Text('跨月日期'),
      ),
      Text('当前日期：${_date.toIso8601String().split('T').first}'),
      TextButton(
        onPressed: () async {
          final value = await showSfDateRangePicker(
            context: context,
            initialRange: _range,
            firstDate: DateTime(2025),
            lastDate: DateTime(2027, 12, 31),
            useRootNavigator: false,
          );
          if (value != null && mounted) setState(() => _range = value);
        },
        child: const Text('跨月范围'),
      ),
      TextButton(
        onPressed: () async {
          final value = await showSfDateTimePicker(
            context: context,
            initialDateTime: _dateTime,
            useRootNavigator: false,
          );
          if (value != null && mounted) setState(() => _dateTime = value);
        },
        child: Text('日期时间：${_dateTime.toString()}'),
      ),
    ],
  );
}
