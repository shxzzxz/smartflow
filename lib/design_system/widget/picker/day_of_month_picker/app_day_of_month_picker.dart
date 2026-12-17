import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button.dart';
import 'package:smartflow/design_system/widget/action/button/sf_button_style.dart';

Future<int?> showAppDayOfMonthPicker({
  required BuildContext context,
  required int? selectedDay,
  String title = '选择日期',
  int maxDay = 31,
}) async {
  final picked = await showDialog<int>(
    context: context,
    builder: (context) => AppDayOfMonthPickerDialog(
      selectedDay: selectedDay,
      title: title,
      maxDay: maxDay,
    ),
  );
  if (picked == null) {
    return selectedDay;
  }
  return picked == 0 ? null : picked;
}

class AppDayOfMonthPickerDialog extends StatefulWidget {
  const AppDayOfMonthPickerDialog({
    required this.selectedDay,
    required this.title,
    this.maxDay = 31,
    super.key,
  });

  final int? selectedDay;
  final String title;
  final int maxDay;

  @override
  State<AppDayOfMonthPickerDialog> createState() =>
      _AppDayOfMonthPickerDialogState();
}

class _AppDayOfMonthPickerDialogState extends State<AppDayOfMonthPickerDialog> {
  late int? _selectedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = widget.selectedDay?.clamp(1, widget.maxDay);
  }

  @override
  Widget build(BuildContext context) {
    final maxDialogHeight =
        MediaQuery.sizeOf(context).height - AppSpacing.space48;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space24,
        vertical: AppSpacing.space24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 336, maxHeight: maxDialogHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space12,
            AppSpacing.space12,
            AppSpacing.space12,
            AppSpacing.space10,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space6,
                  vertical: AppSpacing.space4,
                ),
                child: Text(
                  widget.title,
                  textAlign: TextAlign.center,
                  style: context.appTextStyles.subsectionTitle,
                ),
              ),
              const SizedBox(height: AppSpacing.space6),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: widget.maxDay,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 7,
                  mainAxisSpacing: AppSpacing.space2,
                  crossAxisSpacing: AppSpacing.space2,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, index) {
                  final day = index + 1;
                  return _DayOfMonthButton(
                    day: day,
                    selected: day == _selectedDay,
                    onTap: () => setState(() => _selectedDay = day),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.space10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SfButton(
                    onPressed: () => Navigator.of(context).pop(0),
                    label: '不设置',
                    style: const SfButtonStyle.borderless(),
                  ),
                  const SizedBox(width: AppSpacing.space8),
                  SfButton(
                    onPressed: () => Navigator.of(context).pop(),
                    label: '取消',
                    style: const SfButtonStyle.borderless(),
                  ),
                  const SizedBox(width: AppSpacing.space8),
                  SfButton(
                    onPressed: () => Navigator.of(context).pop(_selectedDay),
                    label: '确定',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayOfMonthButton extends StatelessWidget {
  const _DayOfMonthButton({
    required this.day,
    required this.selected,
    required this.onTap,
  });

  final int day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: selected ? colors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(AppRadius.radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.radiusSm),
        child: Center(
          child: Text(
            '$day',
            style: context.appTextStyles.detailValue.copyWith(
              color: selected ? colors.onPrimary : colors.onSurface,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ),
    );
  }
}
