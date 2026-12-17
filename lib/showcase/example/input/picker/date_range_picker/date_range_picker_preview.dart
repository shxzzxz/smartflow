import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class DateRangePickerPreview extends StatefulWidget {
  const DateRangePickerPreview({super.key});

  @override
  State<DateRangePickerPreview> createState() => _DateRangePickerPreviewState();
}

class _DateRangePickerPreviewState extends State<DateRangePickerPreview> {
  var _value = DateTimeRange(
    start: DateTime(2026, 5, 1),
    end: DateTime(2026, 5, 20),
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space8,
    children: [
      OutlinedButton.icon(
        onPressed: () async {
          final picked = await showAppDateRangePicker(
            context: context,
            initialRange: _value,
            firstDate: DateTime(2025),
            lastDate: DateTime(2027, 12, 31),
          );
          if (picked == null || !mounted) return;
          setState(() => _value = picked);
        },
        icon: const Icon(Icons.calendar_today_rounded),
        label: const Text('选择日期范围'),
      ),
      Text(
        '${_value.start.year}/${_value.start.month}/${_value.start.day} 至 ${_value.end.year}/${_value.end.month}/${_value.end.day}',
        style: context.appTextStyles.formValueEmphasis,
      ),
    ],
  );
}
