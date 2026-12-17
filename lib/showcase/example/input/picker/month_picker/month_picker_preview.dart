import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class MonthPickerPreview extends StatefulWidget {
  const MonthPickerPreview({super.key});
  @override
  State<MonthPickerPreview> createState() => _MonthPickerPreviewState();
}

class _MonthPickerPreviewState extends State<MonthPickerPreview> {
  var _visibleMonth = DateTime(2026, 5);

  @override
  Widget build(BuildContext context) => _monthPickerPreview();

  Widget _monthPickerPreview() {
    return AppMonthSelector(
      visibleMonth: _visibleMonth,
      onPreviousMonth: () => setState(
        () => _visibleMonth = DateTime(
          _visibleMonth.year,
          _visibleMonth.month - 1,
        ),
      ),
      onMonthPressed: () async {
        final picked = await showAppMonthPicker(
          context: context,
          initialMonth: _visibleMonth,
        );
        if (picked == null || !mounted) return;
        setState(() => _visibleMonth = picked);
      },
      onNextMonth: () => setState(
        () => _visibleMonth = DateTime(
          _visibleMonth.year,
          _visibleMonth.month + 1,
        ),
      ),
    );
  }
}
