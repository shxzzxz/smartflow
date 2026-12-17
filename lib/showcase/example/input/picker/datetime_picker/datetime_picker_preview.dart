import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class DateTimePickerPreview extends StatefulWidget {
  const DateTimePickerPreview({super.key});

  @override
  State<DateTimePickerPreview> createState() => _DateTimePickerPreviewState();
}

class _DateTimePickerPreviewState extends State<DateTimePickerPreview> {
  var _value = DateTime(2026, 5, 20, 9, 30);

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space8,
    children: [
      OutlinedButton.icon(
        onPressed: () async {
          final picked = await showAppDateTimePicker(
            context: context,
            initialDateTime: _value,
          );
          if (picked == null || !mounted) return;
          setState(() => _value = picked);
        },
        icon: const Icon(Icons.calendar_today_rounded),
        label: const Text('选择日期时间'),
      ),
      Text(
        '${_value.year}年${_value.month}月${_value.day}日 ${TimeOfDay.fromDateTime(_value).format(context)}',
        style: context.appTextStyles.formValueEmphasis,
      ),
    ],
  );
}
