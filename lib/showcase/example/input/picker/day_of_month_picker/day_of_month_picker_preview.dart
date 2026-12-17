import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class DayOfMonthPickerPreview extends StatefulWidget {
  const DayOfMonthPickerPreview({super.key});

  @override
  State<DayOfMonthPickerPreview> createState() =>
      _DayOfMonthPickerPreviewState();
}

class _DayOfMonthPickerPreviewState extends State<DayOfMonthPickerPreview> {
  var _value = 15;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space8,
    children: [
      OutlinedButton.icon(
        onPressed: () async {
          final picked = await showAppDayOfMonthPicker(
            context: context,
            selectedDay: _value,
          );
          if (picked == null || !mounted) return;
          setState(() => _value = picked);
        },
        icon: const Icon(Icons.calendar_today_rounded),
        label: const Text('选择每月日期'),
      ),
      Text('每月 $_value 日', style: context.appTextStyles.formValueEmphasis),
    ],
  );
}
