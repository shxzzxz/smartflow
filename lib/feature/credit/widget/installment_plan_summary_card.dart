import 'package:flutter/material.dart';

import '../../../application/credit/credit_query_api.dart';
import '../../../core/money/money.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../presentation/loan_calculator_presentation.dart';
import '../presentation/contract_status_presentation.dart';

class InstallmentPlanSummaryCard extends StatelessWidget {
  const InstallmentPlanSummaryCard({
    required this.metrics,
    this.title = '还款计划',
    this.principal,
    this.periodCount,
    this.contractStatus,
    super.key,
  });

  final ContractMetrics metrics;
  final String title;
  final Money? principal;
  final int? periodCount;
  final InstallmentContractStatus? contractStatus;

  @override
  Widget build(BuildContext context) => SfSummaryCard(
    title: title,
    trailing: contractStatus != null
        ? SfLabel.fromData(
            data: contractStatusBadgePresentation(contractStatus!),
          )
        : periodCount == null
        ? null
        : SfLabel.fromData(
            data: SfLabelData(
              label: '$periodCount 期',
              tone: SfStatusTone.primary,
            ),
          ),
    mainItems: [
      SfSummaryItem(label: '总还款', value: metrics.totalRepayment.format()),
      SfSummaryItem(label: '总利息', value: metrics.totalInterest.format()),
      SfSummaryItem(label: '总手续费', value: metrics.totalFee.format()),
    ],
    supportingItems: [
      if (principal case final amount?)
        SfSummaryItem(label: '本金', value: amount.format()),
      if (metrics.isAvailable)
        SfSummaryItem(
          label: '实际年化（XIRR）',
          value: formatRatePercent(metrics.xirr),
        )
      else
        SfSummaryItem(
          label: '指标不可用',
          value: contractMetricsUnavailableLabel(metrics.unavailableReason!),
          span: 2,
        ),
    ],
  );
}
