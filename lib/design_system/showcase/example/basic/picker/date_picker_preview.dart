import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';

class DatePickerPreview extends StatefulWidget {
  const DatePickerPreview({super.key});
  @override
  State<DatePickerPreview> createState() => _DatePickerPreviewState();
}

class _DatePickerPreviewState extends State<DatePickerPreview> {
  var _selectedDate = DateTime(2026, 5, 20);

  @override
  Widget build(BuildContext context) => _datePickerPreview();

  Widget _datePickerPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space8,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final picked = await showAppDatePicker(
              context: context,
              initialDate: _selectedDate,
            );
            if (picked == null || !mounted) return;
            setState(() => _selectedDate = picked);
          },
          icon: const Icon(Icons.calendar_today_rounded),
          label: const Text('选择日期'),
        ),
        Text(
          '${_selectedDate.year}年${_selectedDate.month}月${_selectedDate.day}日',
          style: context.appTextStyles.formValueEmphasis,
        ),
      ],
    );
  }
}
