import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/header.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/navigation/page_header/app_page_header.dart';

/// 居中的 `< YYYY年MM月 >`；点击箭头或左右滑动切换，点击月份选择。
class AppMonthSelector extends StatefulWidget {
  const AppMonthSelector({
    required this.visibleMonth,
    required this.onPreviousMonth,
    required this.onMonthPressed,
    required this.onNextMonth,
    super.key,
  });

  final DateTime visibleMonth;
  final VoidCallback onPreviousMonth;
  final VoidCallback onMonthPressed;
  final VoidCallback onNextMonth;

  @override
  State<AppMonthSelector> createState() => _AppMonthSelectorState();
}

class _AppMonthSelectorState extends State<AppMonthSelector> {
  double _dragDistance = 0;

  @override
  Widget build(BuildContext context) {
    final month = widget.visibleMonth;
    return Semantics(
      customSemanticsActions: {
        const CustomSemanticsAction(label: '上个月'): widget.onPreviousMonth,
        const CustomSemanticsAction(label: '下个月'): widget.onNextMonth,
      },
      child: GestureDetector(
        onHorizontalDragStart: (_) => _dragDistance = 0,
        onHorizontalDragUpdate: (details) =>
            _dragDistance += details.primaryDelta ?? 0,
        onHorizontalDragEnd: (_) {
          if (_dragDistance.abs() < AppHeaderTokens.monthSwipeDistance) return;
          if (_dragDistance < 0) {
            widget.onNextMonth();
          } else {
            widget.onPreviousMonth();
          }
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppHeaderIconButton(
              icon: RemixIcons.arrow_left_s_line,
              compact: true,
              tooltip: '上个月',
              onPressed: widget.onPreviousMonth,
            ),
            Flexible(
              child: Tooltip(
                message: '选择月份',
                child: InkWell(
                  onTap: widget.onMonthPressed,
                  borderRadius: BorderRadius.circular(AppRadius.radiusLg),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space0,
                      vertical: AppSpacing.space8,
                    ),
                    child: Text(
                      '${month.year}年${month.month.toString().padLeft(2, '0')}月',
                      style: context.appTextStyles.dateNavigationTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ),
            AppHeaderIconButton(
              icon: RemixIcons.arrow_right_s_line,
              compact: true,
              tooltip: '下个月',
              onPressed: widget.onNextMonth,
            ),
          ],
        ),
      ),
    );
  }
}
