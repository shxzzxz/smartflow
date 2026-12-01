import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../design_system/token/spacing.dart';
import '../../design_system/widget/app_empty_state.dart';
import '../../design_system/widget/app_list_section.dart';
import '../../design_system/widget/app_surface.dart';
import 'holding_detail_page.dart';
import 'investment_detail_widgets.dart';
import 'investment_view_model.dart';

class InvestmentHoldingsPreview extends ConsumerWidget {
  const InvestmentHoldingsPreview({required this.account, super.key});
  final String account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pricing = ref.watch(
      pricingProvider((account: account, holding: null)),
    );
    if (ref.watch(investmentAccountProvider(account)).hasError ||
        (pricing.failed && pricing.value == null)) {
      return const AppSurface(
        child: AppEmptyState(
          title: '持仓加载失败',
          layout: AppEmptyStateLayout.inline,
        ),
      );
    }
    if (pricing.value case final valuation?) {
      return InvestmentHoldingsList(
        account: account,
        rows: valuation.rows.take(2),
      );
    }
    return const AppSurface(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.space20),
        child: Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class InvestmentHoldingsList extends ConsumerWidget {
  const InvestmentHoldingsList({
    required this.account,
    required this.rows,
    this.header,
    super.key,
  });
  final String account;
  final Iterable<PricedHolding> rows;
  final Widget? header;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppListSection(
    header: header,
    children: [
      if (rows.isEmpty)
        const AppEmptyState(title: '暂无持仓', layout: AppEmptyStateLayout.inline),
      for (final row in rows)
        InvestmentHoldingRow(
          row: row,
          onTap: () async {
            await Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => HoldingDetailPage(
                  account: account,
                  holding: row.key,
                  initial: row,
                ),
              ),
            );
            if (context.mounted) {
              ref
                  .read(
                    pricingProvider((account: account, holding: null)).notifier,
                  )
                  .revalue();
            }
          },
        ),
    ],
  );
}
