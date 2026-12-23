import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import '../header_stage.dart';

class MonthSelectorPreview extends StatefulWidget {
  const MonthSelectorPreview({super.key});

  @override
  State<MonthSelectorPreview> createState() => _MonthSelectorPreviewState();
}

class _MonthSelectorPreviewState extends State<MonthSelectorPreview> {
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
    );
    if (month != null && mounted) setState(() => _month = month);
  }

  @override
  Widget build(BuildContext context) => headerExample(
    context,
    '三段同行与紧凑月份选择',
    AppPageHeader.custom(
      singleRow: true,
      leading: AppHeaderIconButton(
        icon: _showLunar ? RemixIcons.eye_line : RemixIcons.eye_off_line,
        tooltip: _showLunar ? '隐藏农历' : '显示农历',
        selected: _showLunar,
        onPressed: () => setState(() => _showLunar = !_showLunar),
      ),
      titleContent: AppMonthSelector(
        visibleMonth: _month,
        onPreviousMonth: () => _shiftMonth(-1),
        onNextMonth: () => _shiftMonth(1),
        onMonthPressed: _pickMonth,
      ),
      actions: [
        AppHeaderIconButton(
          icon: RemixIcons.calendar_check_line,
          tooltip: '回到今天',
          onPressed: () {
            final now = DateTime.now();
            setState(() => _month = DateTime(now.year, now.month));
          },
        ),
        AppHeaderIconButton(
          icon: RemixIcons.pie_chart_2_line,
          tooltip: '本月统计',
          onPressed: () => showcaseMessage(context, '本月统计'),
        ),
      ],
    ),
  );
}
