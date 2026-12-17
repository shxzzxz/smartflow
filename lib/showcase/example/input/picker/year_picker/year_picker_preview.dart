import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class YearPickerPreview extends StatefulWidget {
  const YearPickerPreview({super.key});

  @override
  State<YearPickerPreview> createState() => _YearPickerPreviewState();
}

class _YearPickerPreviewState extends State<YearPickerPreview> {
  var _value = 2026;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space8,
    children: [
      OutlinedButton.icon(
        onPressed: () async {
          final picked = await showAppYearPicker(
            context: context,
            initialYear: _value,
          );
          if (picked == null || !mounted) return;
          setState(() => _value = picked);
        },
        icon: const Icon(Icons.calendar_today_rounded),
        label: const Text('选择年份'),
      ),
      Text('$_value年', style: context.appTextStyles.formValueEmphasis),
    ],
  );
}
