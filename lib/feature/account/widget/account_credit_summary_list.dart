import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/presentation/finance_summary_row_presentation.dart';
import 'package:smartflow/feature/shared/widget/finance/finance_summary_row.dart';

class AccountCreditSummaryList extends StatelessWidget {
  const AccountCreditSummaryList({
    required this.items,
    required this.emptyMessage,
    required this.onTap,
    super.key,
  });

  final List<FinanceSummaryRowPresentation> items;
  final String emptyMessage;
  final ValueChanged<FinanceSummaryRowPresentation> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return SfCard(
        padding: EdgeInsets.zero,
        child: SfStateView.empty(
          layout: SfStateViewLayout.inline,
          title: emptyMessage,
        ),
      );
    }

    return SfListSection(
      children: [
        for (final item in items)
          FinanceSummaryRow(presentation: item, onTap: () => onTap(item)),
      ],
    );
  }
}
