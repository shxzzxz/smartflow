import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';

class TimePickerPreview extends StatefulWidget {
  const TimePickerPreview({super.key});
  @override
  State<TimePickerPreview> createState() => _TimePickerPreviewState();
}

class _TimePickerPreviewState extends State<TimePickerPreview> {
  var _selectedTime = const TimeOfDay(hour: 9, minute: 30);

  @override
  Widget build(BuildContext context) => _timePickerPreview();

  Widget _timePickerPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space8,
      children: [
        OutlinedButton.icon(
          onPressed: () async {
            final picked = await showAppTimePicker(
              context: context,
              initialTime: _selectedTime,
            );
            if (picked == null || !mounted) return;
            setState(() => _selectedTime = picked);
          },
          icon: const Icon(Icons.schedule_rounded),
          label: const Text('选择时间'),
        ),
        Text(
          '${_selectedTime.hour.toString().padLeft(2, '0')}:'
          '${_selectedTime.minute.toString().padLeft(2, '0')}',
          style: context.appTextStyles.formValueEmphasis,
        ),
      ],
    );
  }
}
