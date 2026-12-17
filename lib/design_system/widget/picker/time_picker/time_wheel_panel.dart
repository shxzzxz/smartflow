import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/radius.dart';

const double timeWheelItemExtent = 34.0;
const int _loopBase = 120;

class TimeWheelPanel extends StatelessWidget {
  const TimeWheelPanel({
    super.key,
    required this.selectedHour,
    required this.selectedMinute,
    required this.hourController,
    required this.minuteController,
    required this.itemExtent,
    required this.onHourChanged,
    required this.onMinuteChanged,
  });

  final int selectedHour;
  final int selectedMinute;
  final FixedExtentScrollController hourController;
  final FixedExtentScrollController minuteController;
  final double itemExtent;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 102,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            height: itemExtent,
            decoration: BoxDecoration(
              color: colors.primaryContainer.withValues(alpha: 0.26),
              borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: _TimeWheel(
                  controller: hourController,
                  itemCount: 24,
                  selectedIndex: selectedHour,
                  itemExtent: itemExtent,
                  labelBuilder: (index) => '${_two(index)} 时',
                  onSelectedItemChanged: onHourChanged,
                ),
              ),
              Expanded(
                child: _TimeWheel(
                  controller: minuteController,
                  itemCount: 60,
                  selectedIndex: selectedMinute,
                  itemExtent: itemExtent,
                  labelBuilder: (index) => '${_two(index)} 分',
                  onSelectedItemChanged: onMinuteChanged,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimeWheel extends StatelessWidget {
  const _TimeWheel({
    required this.controller,
    required this.itemCount,
    required this.selectedIndex,
    required this.itemExtent,
    required this.labelBuilder,
    required this.onSelectedItemChanged,
  });

  final FixedExtentScrollController controller;
  final int itemCount;
  final int selectedIndex;
  final double itemExtent;
  final String Function(int index) labelBuilder;
  final ValueChanged<int> onSelectedItemChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: itemExtent,
      physics: const FixedExtentScrollPhysics(),
      diameterRatio: 1.25,
      perspective: 0.003,
      overAndUnderCenterOpacity: 0.42,
      onSelectedItemChanged: (index) =>
          onSelectedItemChanged(index % itemCount),
      childDelegate: ListWheelChildLoopingListDelegate(
        children: [
          for (var index = 0; index < itemCount; index++)
            Center(
              child: Text(
                labelBuilder(index),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.appTextStyles
                    .segmentedControlLabel(selected: index == selectedIndex)
                    .copyWith(
                      color: index == selectedIndex
                          ? colors.onSurface
                          : colors.onSurfaceVariant,
                    ),
              ),
            ),
        ],
      ),
    );
  }
}

int timeWheelInitialItem(int value, int itemCount) {
  return itemCount * _loopBase + value;
}

String _two(int value) => value.toString().padLeft(2, '0');
