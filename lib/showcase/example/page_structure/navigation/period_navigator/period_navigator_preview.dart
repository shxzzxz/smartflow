import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:remixicon/remixicon.dart';
import '../header_stage.dart';

class PeriodNavigatorPlayground extends StatefulWidget {
  const PeriodNavigatorPlayground({super.key});
  @override
  State<PeriodNavigatorPlayground> createState() =>
      _PeriodNavigatorPlaygroundState();
}

class _PeriodNavigatorPlaygroundState extends State<PeriodNavigatorPlayground> {
  var _unit = SfPeriodGranularity.month;
  var _value = DateTime(2026, 12, 28);
  var _previous = true;
  var _next = true;

  void _shift(int delta) {
    final date = _value;
    setState(
      () => _value = switch (_unit) {
        SfPeriodGranularity.day => DateTime(
          date.year,
          date.month,
          date.day + delta,
        ),
        SfPeriodGranularity.month => DateTime(date.year, date.month + delta),
        SfPeriodGranularity.year => DateTime(date.year + delta),
      },
    );
  }

  Future<void> _select() async {
    final date = await showSfDatePicker(
      context: context,
      initialDate: _value,
      useRootNavigator: false,
      granularity: switch (_unit) {
        SfPeriodGranularity.day => SfDatePickerGranularity.date,
        SfPeriodGranularity.month => SfDatePickerGranularity.month,
        SfPeriodGranularity.year => SfDatePickerGranularity.year,
      },
    );
    if (mounted && date != null) setState(() => _value = date);
  }

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Center(
      child: SfPeriodNavigator(
        value: _value,
        granularity: _unit,
        onPrevious: _previous ? () => _shift(-1) : null,
        onNext: _next ? () => _shift(1) : null,
        onSelect: _select,
      ),
    ),
    controls: [
      ShowcaseChoice(
        label: '周期单位',
        property: 'granularity',
        value: _unit,
        options: const {
          SfPeriodGranularity.day: '日',
          SfPeriodGranularity.month: '月',
          SfPeriodGranularity.year: '年',
        },
        onChanged: (unit) => setState(() => _unit = unit),
      ),
      ShowcaseToggle(
        label: '允许向前切换',
        property: 'onPrevious',
        value: _previous,
        onChanged: (value) => setState(() => _previous = value),
      ),
      ShowcaseToggle(
        label: '允许向后切换',
        property: 'onNext',
        value: _next,
        onChanged: (value) => setState(() => _next = value),
      ),
    ],
  );
}

class PeriodNavigatorPreview extends StatefulWidget {
  const PeriodNavigatorPreview({super.key});

  @override
  State<PeriodNavigatorPreview> createState() => _PeriodNavigatorPreviewState();
}

class _PeriodNavigatorPreviewState extends State<PeriodNavigatorPreview> {
  var _month = DateTime(2026, 11);
  var _showLunar = true;

  void _shiftMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  Future<void> _pickMonth() async {
    final month = await showSfDatePicker(
      context: context,
      initialDate: _month,
      granularity: SfDatePickerGranularity.month,
      useRootNavigator: false,
    );
    if (month != null && mounted) setState(() => _month = month);
  }

  @override
  Widget build(BuildContext context) => headerExample(
    context,
    '顶栏月份切换',
    SfTopAppBar.custom(
      leading: SfIconButton(
        icon: Icon(_showLunar ? RemixIcons.eye_line : RemixIcons.eye_off_line),
        tooltip: _showLunar ? '隐藏农历' : '显示农历',
        selected: _showLunar,
        onPressed: () => setState(() => _showLunar = !_showLunar),
      ),
      titleContent: SfPeriodNavigator(
        value: _month,
        onPrevious: () => _shiftMonth(-1),
        onNext: () => _shiftMonth(1),
        onSelect: _pickMonth,
      ),
      actions: [
        SfIconButton(
          icon: const Icon(RemixIcons.calendar_check_line),
          tooltip: '回到今天',
          onPressed: () {
            final now = DateTime.now();
            setState(() => _month = DateTime(now.year, now.month));
          },
        ),
        SfIconButton(
          icon: const Icon(RemixIcons.pie_chart_2_line),
          tooltip: '本月统计',
          onPressed: () => showcaseMessage(context, '本月统计'),
        ),
      ],
    ),
  );
}
