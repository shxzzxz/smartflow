import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class SummaryCardPreview extends StatelessWidget {
  const SummaryCardPreview({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space12,
    children: [
      SfSectionHeader(title: '普通概览'),
      SfSummaryCard(
        title: '信用卡账单',
        trailing: SfLabel(label: '已出账'),
        mainItems: [
          SfSummaryItem(label: '账单金额', value: '3,280.00'),
          SfSummaryItem(label: '待还金额', value: '1,080.00'),
        ],
        supportingItems: [
          SfSummaryItem(label: '还款日', value: '1 月 15 日'),
          SfSummaryItem(
            label: '账单周期',
            value: '11 月 26 日至 12 月 25 日',
            span: 2,
            maxLines: 2,
          ),
        ],
      ),
      SizedBox(height: AppSpacing.space4),
      SfSectionHeader(title: '强调概览'),
      SfSummaryCard(
        title: '投资账户',
        variant: SfSummaryCardVariant.accent,
        trailing: Text('CNY'),
        mainItems: [
          SfSummaryItem(label: '参考总值', value: '128,560.00'),
          SfSummaryItem(label: '持有收益', value: '+6,280.00'),
        ],
        supportingItems: [
          SfSummaryItem(label: '持有产品', value: '8 项'),
          SfSummaryItem(label: '更新于', value: '15:00'),
        ],
      ),
    ],
  );
}
