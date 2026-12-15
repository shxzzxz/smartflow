import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_date_picker_panel.dart';

class DatePickerPanelPreview extends StatefulWidget {
  const DatePickerPanelPreview({super.key});
  @override
  State<DatePickerPanelPreview> createState() => _DatePickerPanelPreviewState();
}

class _DatePickerPanelPreviewState extends State<DatePickerPanelPreview> {
  final _selectedDate = DateTime(2026, 5, 20);
  DateTimeRange? _panelRange;

  @override
  Widget build(BuildContext context) => _datePickerPanelPreview();

  Widget _datePickerPanelPreview() {
    final range = _panelRange;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space8,
      children: [
        AppDatePickerPanel(
          granularity: AppDatePickerGranularity.date,
          mode: AppDatePickerMode.range,
          initialValue: _selectedDate,
          onRangeChanged: (picked, _) => setState(() => _panelRange = picked),
        ),
        Text(
          range == null
              ? '点选起止日期，点击标题可切换月份 / 年份视图'
              : '${range.start.year}.${range.start.month}.${range.start.day} - '
                    '${range.end.year}.${range.end.month}.${range.end.day}',
          style: context.appTextStyles.formValueEmphasis,
        ),
      ],
    );
  }
}
