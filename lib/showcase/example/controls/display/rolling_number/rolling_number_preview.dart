import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

class RollingNumberPreview extends StatefulWidget {
  const RollingNumberPreview({super.key});

  @override
  State<RollingNumberPreview> createState() => _RollingNumberPreviewState();
}

class _RollingNumberPreviewState extends State<RollingNumberPreview> {
  bool _alternate = false;
  int _count = 128;
  Timer? _timer;

  void _play() {
    setState(() => _alternate = !_alternate);
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      setState(() => _count++);
      if (timer.tick == 8) timer.cancel();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currency = NumberFormat.currency(
      locale: 'zh_CN',
      symbol: '¥',
      decimalDigits: 2,
    );
    return Column(
      spacing: AppSpacing.space24,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        showcaseGroup('数位变化', [
          showcasePair(
            SfMetric(
              label: '整数进位',
              value: SfRollingNumber(value: _alternate ? 100 : 99),
            ),
            SfMetric(
              label: '小数进位',
              value: SfRollingNumber(
                value: _alternate ? 10 : 9.99,
                formatter: (v) => v.toStringAsFixed(2),
              ),
            ),
          ),
          showcasePair(
            SfMetric(
              label: '正负切换',
              value: SfRollingNumber(value: _alternate ? 120 : -100),
            ),
            SfMetric(
              label: '连续计数',
              value: SfRollingNumber(value: _count),
            ),
          ),
          SfMetric(
            label: '账户余额',
            size: SfMetricSize.large,
            value: SfRollingNumber(
              value: _alternate ? 12589 : 12568,
              formatter: currency.format,
            ),
          ),
          SfButton(
            label: '播放示例',
            style: const SfButtonStyle.tonal(),
            onPressed: _play,
          ),
        ]),
      ],
    );
  }
}
