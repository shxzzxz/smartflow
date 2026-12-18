import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/overlay/dialog/sf_dialog.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/picker_dialog_style.dart';
import 'package:smartflow/design_system/widget/picker/date_picker_panel/app_date_picker_panel.dart';

Future<DateTimeRange?> showAppDateRangePicker({
  required BuildContext context,
  required DateTimeRange initialRange,
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  return showSfDialog<DateTimeRange>(
    context: context,
    builder: (context) => AppDateRangePickerDialog(
      initialRange: initialRange,
      firstDate: firstDate,
      lastDate: lastDate,
    ),
  );
}

class AppDateRangePickerDialog extends StatefulWidget {
  const AppDateRangePickerDialog({
    required this.initialRange,
    required this.firstDate,
    required this.lastDate,
    super.key,
  });

  final DateTimeRange initialRange;
  final DateTime firstDate;
  final DateTime lastDate;

  @override
  State<AppDateRangePickerDialog> createState() =>
      _AppDateRangePickerDialogState();
}

class _AppDateRangePickerDialogState extends State<AppDateRangePickerDialog> {
  late DateTime _start;
  late DateTime _end;
  bool _selectingEnd = false;

  @override
  void initState() {
    super.initState();
    _start = _clampDate(widget.initialRange.start);
    _end = _clampDate(widget.initialRange.end);
    if (_end.isBefore(_start)) _end = _start;
  }

  @override
  Widget build(BuildContext context) {
    return SfDialog(
      style: pickerDialogStyle,
      secondaryAction: SfDialogAction(
        label: '取消',
        onPressed: () => Navigator.of(context).pop(),
      ),
      primaryAction: SfDialogAction(
        label: '确定',
        onPressed: () =>
            Navigator.of(context).pop(DateTimeRange(start: _start, end: _end)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _RangeSummary(start: _start, end: _end, selectingEnd: _selectingEnd),
          const SizedBox(height: AppSpacing.space8),
          AppDatePickerPanel(
            granularity: AppDatePickerGranularity.date,
            mode: AppDatePickerMode.range,
            initialRange: DateTimeRange(start: _start, end: _end),
            firstDate: widget.firstDate,
            lastDate: widget.lastDate,
            onRangeChanged: (range, isComplete) => setState(() {
              _start = range.start;
              _end = range.end;
              _selectingEnd = !isComplete;
            }),
          ),
        ],
      ),
    );
  }

  DateTime _clampDate(DateTime value) {
    final date = DateTime(value.year, value.month, value.day);
    final first = DateTime(
      widget.firstDate.year,
      widget.firstDate.month,
      widget.firstDate.day,
    );
    final last = DateTime(
      widget.lastDate.year,
      widget.lastDate.month,
      widget.lastDate.day,
    );
    if (date.isBefore(first)) return first;
    if (date.isAfter(last)) return last;
    return date;
  }
}

class _RangeSummary extends StatelessWidget {
  const _RangeSummary({
    required this.start,
    required this.end,
    required this.selectingEnd,
  });

  final DateTime start;
  final DateTime end;
  final bool selectingEnd;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space12,
        vertical: AppSpacing.space10,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppRadius.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _RangeDateValue(label: '开始', date: start),
              ),
              const SizedBox(width: AppSpacing.space16),
              Expanded(
                child: _RangeDateValue(label: '结束', date: end),
              ),
            ],
          ),
          if (selectingEnd) ...[
            const SizedBox(height: AppSpacing.space6),
            Text(
              '请选择结束日期',
              style: context.appTextStyles.listSupporting.copyWith(
                color: colors.primary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RangeDateValue extends StatelessWidget {
  const _RangeDateValue({required this.label, required this.date});

  final String label;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.appTextStyles.listSupporting.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        Text(
          '${date.year}.${date.month}.${date.day}',
          style: context.appTextStyles.detailValue,
        ),
      ],
    );
  }
}
