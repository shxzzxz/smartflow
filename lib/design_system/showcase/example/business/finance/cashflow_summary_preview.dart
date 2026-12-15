import 'package:flutter/material.dart';
import 'package:smartflow/widget/business/finance/cashflow_summary_card.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/finance/cashflow_fixtures.dart';

class CashflowSummaryPreview extends StatelessWidget {
  const CashflowSummaryPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        ShowcaseState(
          label: '含环比说明',
          child: PreviewBackdrop(
            child: CashflowSummaryCard(summary: sampleCashflowSummary),
          ),
        ),
        ShowcaseState(
          label: '仅金额',
          child: PreviewBackdrop(
            child: CashflowSummaryCard(
              summary: sampleCashflowSummary,
              showCaptions: false,
            ),
          ),
        ),
      ],
    );
  }
}
