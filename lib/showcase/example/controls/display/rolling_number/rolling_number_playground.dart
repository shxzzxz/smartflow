import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/token/typography.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class RollingNumberPlayground extends StatefulWidget {
  const RollingNumberPlayground({super.key});

  @override
  State<RollingNumberPlayground> createState() =>
      _RollingNumberPlaygroundState();
}

class _RollingNumberPlaygroundState extends State<RollingNumberPlayground> {
  final _random = Random();
  Timer? _timer;
  int _value = 999;
  int _precision = 0;
  bool _grouping = true;
  bool _animateOnMount = false;
  var _animation = SfNumberAnimation.roll;
  var _direction = SfNumberDirection.auto;
  var _duration = AppMotion.numberRoll;
  Curve _curve = AppMotion.numberDecelerate;

  void _toggleTimer() {
    setState(() {
      if (_timer == null) {
        _timer = Timer.periodic(const Duration(milliseconds: 180), (_) {
          setState(() => _value++);
        });
      } else {
        _timer?.cancel();
        _timer = null;
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final format = NumberFormat.decimalPattern('zh_CN')
      ..minimumFractionDigits = _precision
      ..maximumFractionDigits = _precision;
    if (!_grouping) format.turnOffGrouping();
    return ShowcaseTabbedPlayground(
      tabLabels: const ['数值', '格式', '动效'],
      backgroundTab: null,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space16,
        children: [
          SfRollingNumber(
            key: ValueKey(_animateOnMount),
            value: _value,
            formatter: format.format,
            textStyle: Theme.of(context).textTheme.displaySmall?.copyWith(
              fontWeight: AppTypography.titleWeight,
            ),
            animation: _animation,
            direction: _direction,
            duration: _duration,
            curve: _curve,
            animateOnMount: _animateOnMount,
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppSpacing.space8,
            runSpacing: AppSpacing.space8,
            children: [
              SfButton(
                label: '-1',
                style: SfButtonDefaults.compact,
                onPressed: () => setState(() => _value--),
              ),
              SfButton(
                label: '+1',
                style: SfButtonDefaults.compact,
                onPressed: () => setState(() => _value++),
              ),
              SfButton(
                label: '随机数',
                style: SfButtonDefaults.compact,
                onPressed: () =>
                    setState(() => _value = _random.nextInt(200000) - 100000),
              ),
              SfButton(
                label: _timer == null ? '连续变化' : '停止',
                style: SfButtonDefaults.compact,
                onPressed: _toggleTimer,
              ),
            ],
          ),
        ],
      ),
      common: [
        ShowcaseChoice(
          label: '起始数值',
          property: 'value',
          value: _value,
          options: {
            -100: '-100',
            0: '0',
            99: '99',
            999: '999',
            12568: '12,568',
            _value: format.format(_value),
          },
          onChanged: (v) => setState(() => _value = v),
        ),
        ShowcaseToggle(
          label: '首次展示动画',
          property: 'animateOnMount',
          value: _animateOnMount,
          onChanged: (v) => setState(() => _animateOnMount = v),
        ),
      ],
      appearance: [
        ShowcaseChoice(
          label: '小数位数',
          property: 'formatter',
          value: _precision,
          options: const {0: '整数', 1: '一位', 2: '两位', 3: '三位'},
          onChanged: (v) => setState(() => _precision = v),
        ),
        ShowcaseToggle(
          label: '千分位分隔',
          property: 'formatter',
          value: _grouping,
          onChanged: (v) => setState(() => _grouping = v),
        ),
      ],
      interaction: [
        ShowcaseChoice(
          label: '动画效果',
          property: 'animation',
          value: _animation,
          options: const {
            SfNumberAnimation.roll: '滚动',
            SfNumberAnimation.fade: '淡入淡出',
            SfNumberAnimation.none: '直接更新',
          },
          onChanged: (v) => setState(() => _animation = v),
        ),
        if (_animation == SfNumberAnimation.roll)
          ShowcaseChoice(
            label: '滚动方向',
            property: 'direction',
            value: _direction,
            options: const {
              SfNumberDirection.auto: '跟随增减',
              SfNumberDirection.up: '向上',
              SfNumberDirection.down: '向下',
            },
            onChanged: (v) => setState(() => _direction = v),
          ),
        if (_animation != SfNumberAnimation.none) ...[
          ShowcaseSlider(
            label: '动画时长',
            property: 'duration',
            min: 80,
            max: 800,
            unit: 'ms',
            value: _duration.inMilliseconds.toDouble(),
            onChanged: (v) =>
                setState(() => _duration = Duration(milliseconds: v.round())),
          ),
          ShowcaseChoice<Curve>(
            label: '动画曲线',
            property: 'curve',
            value: _curve,
            options: const {
              AppMotion.numberDecelerate: '快速减速',
              Curves.easeInOut: '缓入缓出',
              Curves.linear: '线性',
            },
            onChanged: (v) => setState(() => _curve = v),
          ),
        ],
      ],
    );
  }
}
