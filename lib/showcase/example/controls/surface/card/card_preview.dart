import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class CardPreview extends StatelessWidget {
  const CardPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space12,
    children: [
      const SfSectionHeader(title: '标题与独立操作'),
      SfCard(
        title: '月度预算',
        description: '12 月 1 日至 31 日',
        onTitleTap: () => showcaseMessage(context, '已打开预算明细'),
        titleActionIcon: Icons.chevron_right_rounded,
        trailing: SfButton(
          label: '调整',
          style: SfButtonDefaults.compact,
          onPressed: () => showcaseMessage(context, '已打开预算调整'),
        ),
        child: const SfMetric(
          label: '剩余预算',
          value: Text('2,480.00'),
          unit: '元',
        ),
      ),
      const SizedBox(height: AppSpacing.space4),
      const SfSectionHeader(title: '整卡操作'),
      SfCard(
        variant: SfCardVariant.outlined,
        onTap: () => showcaseMessage(context, '已打开账单'),
        child: const SfMetric(
          label: '待还账单',
          value: Text('1,080.00'),
          trailing: Icon(Icons.chevron_right_rounded),
        ),
      ),
      SfCard(
        variant: SfCardVariant.elevated,
        pressFeedback: SfPressFeedback.tilt,
        onTap: () => showcaseMessage(context, '已打开账户'),
        child: const SfMetric(
          label: '储蓄账户',
          value: Text('36,520.00'),
          unit: '元',
        ),
      ),
    ],
  );
}
