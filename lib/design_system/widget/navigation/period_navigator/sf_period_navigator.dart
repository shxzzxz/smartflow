import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/gestures.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/header.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import '../../action/icon_button/sf_icon_button.dart';
import '../../action/button/sf_button_style.dart';

enum SfPeriodGranularity { day, month, year }

/// 前后切换和选择由页面处理，空回调同时停用对应的按钮、滑动和辅助操作。
class SfPeriodNavigator extends StatefulWidget {
  const SfPeriodNavigator({
    required this.value,
    required this.onPrevious,
    required this.onSelect,
    required this.onNext,
    super.key,
    this.granularity = SfPeriodGranularity.month,
    this.label,
  });

  final DateTime value;
  final SfPeriodGranularity granularity;
  final String? label;
  final VoidCallback? onPrevious;
  final VoidCallback onSelect;
  final VoidCallback? onNext;

  @override
  State<SfPeriodNavigator> createState() => _SfPeriodNavigatorState();
}

class _SfPeriodNavigatorState extends State<SfPeriodNavigator> {
  double _dragDistance = 0;
  double _direction = 1;

  @override
  void didUpdateWidget(SfPeriodNavigator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _direction = widget.value.isBefore(oldWidget.value) ? -1 : 1;
    }
    if (oldWidget.granularity != widget.granularity ||
        oldWidget.value != widget.value) {
      _dragDistance = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final previousLabel = _relativeLabel(previous: true);
    final nextLabel = _relativeLabel(previous: false);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final label =
        widget.label ?? _periodLabel(widget.value, widget.granularity);

    final rtl = Directionality.of(context) == TextDirection.rtl;
    final current = ValueKey((widget.granularity, label));
    final title = Text(
      label,
      textAlign: TextAlign.center,
      style: context.appTextStyles.dateNavigationTitle,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    const arrowStyle = SfIconButtonStyle.borderless(
      constraints: BoxConstraints.tightFor(
        width: AppHeaderTokens.compactIconButtonWidth,
        height: AppHeaderTokens.iconButtonSize,
      ),
      colors: SfButtonColors(tone: SfActionTone.primary),
      iconSize: AppHeaderTokens.iconSize,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: previousLabel): ?widget.onPrevious,
        CustomSemanticsAction(label: nextLabel): ?widget.onNext,
      },
      child: Listener(
        onPointerCancel: (_) => _dragDistance = 0,
        child: GestureDetector(
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (_) => _dragDistance = 0,
          onHorizontalDragUpdate: (details) =>
              _dragDistance += details.primaryDelta ?? 0,
          onHorizontalDragEnd: (_) {
            final distance = _dragDistance * (rtl ? -1 : 1);
            _dragDistance = 0;
            if (distance.abs() < AppHeaderTokens.monthSwipeDistance) return;
            (distance < 0 ? widget.onNext : widget.onPrevious)?.call();
          },
          onHorizontalDragCancel: () => _dragDistance = 0,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SfIconButton(
                icon: Icon(
                  rtl
                      ? RemixIcons.arrow_right_s_line
                      : RemixIcons.arrow_left_s_line,
                ),
                style: arrowStyle,
                tooltip: previousLabel,
                onPressed: widget.onPrevious,
              ),
              Flexible(
                child: Tooltip(
                  message: _selectLabel(),
                  child: InkWell(
                    onTap: widget.onSelect,
                    borderRadius: BorderRadius.circular(AppRadius.radiusLg),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.space8,
                      ),
                      child: AnimatedSwitcher(
                        key: ValueKey(reducedMotion),
                        duration: reducedMotion
                            ? Duration.zero
                            : AppMotion.durationStandard,
                        switchInCurve: AppMotion.dialogDecelerate,
                        switchOutCurve: AppMotion.overlayExit,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            textDirection: Directionality.of(context),
                            position: Tween<Offset>(
                              begin: Offset(
                                _direction *
                                    (child.key == current ? .16 : -.16),
                                0,
                              ),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: KeyedSubtree(
                          key: current,
                          child: widget.label == null
                              ? FittedBox(fit: BoxFit.scaleDown, child: title)
                              : title,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SfIconButton(
                icon: Icon(
                  rtl
                      ? RemixIcons.arrow_left_s_line
                      : RemixIcons.arrow_right_s_line,
                ),
                style: arrowStyle,
                tooltip: nextLabel,
                onPressed: widget.onNext,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _relativeLabel({required bool previous}) =>
      switch (widget.granularity) {
        SfPeriodGranularity.day => previous ? '前一天' : '后一天',
        SfPeriodGranularity.month => previous ? '上个月' : '下个月',
        SfPeriodGranularity.year => previous ? '上一年' : '下一年',
      };

  String _selectLabel() => switch (widget.granularity) {
    SfPeriodGranularity.day => '选择日期',
    SfPeriodGranularity.month => '选择月份',
    SfPeriodGranularity.year => '选择年份',
  };
}

String _periodLabel(DateTime value, SfPeriodGranularity granularity) {
  final month = '${value.year}年${value.month.toString().padLeft(2, '0')}月';
  return switch (granularity) {
    SfPeriodGranularity.day => '$month${value.day.toString().padLeft(2, '0')}日',
    SfPeriodGranularity.month => month,
    SfPeriodGranularity.year => '${value.year}年',
  };
}
