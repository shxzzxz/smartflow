import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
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
  var _alignment = SfDialogAlignment.center;
  DateTime _date = DateTime(2026, 5, 20);
  DateTimeRange _range = DateTimeRange(
    start: DateTime(2026, 5, 1),
    end: DateTime(2026, 5, 20),
  );

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space8,
      children: [
        SfButton(
          label: _mode == _DateDemoMode.single ? '选择日期' : '选择范围',
          style: const SfButtonStyle.outlined(),
          onPressed: _open,
        ),
        Text(
          _mode == _DateDemoMode.single
              ? _formatPeriod(_date)
              : '${_formatPeriod(_range.start)} – ${_formatPeriod(_range.end)}',
          style: context.appTextStyles.formValueEmphasis,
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
      if (_mode == _DateDemoMode.single)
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
      ShowcaseChoice<SfDialogAlignment>(
        label: '弹窗位置',
        property: 'alignment',
        value: _alignment,
        options: const {
          SfDialogAlignment.center: '居中',
          SfDialogAlignment.bottom: '底部悬浮',
          SfDialogAlignment.auto: '自动',
        },
        onChanged: (value) => setState(() => _alignment = value),
      ),
    ],
  );

  String _formatPeriod(DateTime date) => switch (_granularity) {
    SfDatePickerGranularity.year => '${date.year}年',
    SfDatePickerGranularity.month => '${date.year}年${date.month}月',
    SfDatePickerGranularity.date => date.toIso8601String().split('T').first,
  };

  Future<void> _open() async {
    if (_mode == _DateDemoMode.range) {
      final range = await showSfDateRangePicker(
        context: context,
        initialRange: _range,
        firstDate: DateTime(2025),
        lastDate: DateTime(2027, 12, 31),
        granularity: _granularity,
        alignment: _alignment,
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
      alignment: _alignment,
      useRootNavigator: false,
    );
    if (date != null && mounted) setState(() => _date = date);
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
    spacing: AppSpacing.space8,
    children: [
      SfButton(
        label: '单日 · ${_date.toIso8601String().split('T').first}',
        style: const SfButtonStyle.outlined(),
        onPressed: () async {
          final value = await showSfDatePicker(
            context: context,
            initialDate: _date,
            useRootNavigator: false,
          );
          if (value != null && mounted) setState(() => _date = value);
        },
      ),
      SfButton(
        label: '跨月范围',
        style: const SfButtonStyle.outlined(),
        description:
            '${_range.start.toIso8601String().split('T').first} – '
            '${_range.end.toIso8601String().split('T').first}',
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
      ),
      SfButton(
        label: '日期时间',
        style: const SfButtonStyle.outlined(),
        description: _dateTime.toString().substring(0, 16),
        onPressed: () async {
          final value = await showSfDateTimePicker(
            context: context,
            initialDateTime: _dateTime,
            useRootNavigator: false,
          );
          if (value != null && mounted) setState(() => _dateTime = value);
        },
      ),
    ],
  );
}
