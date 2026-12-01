import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/money/money.dart';
import '../../core/time/date_label.dart';
import '../../design_system/widget/app_swipe_action.dart';
import '../../design_system/widget/app_status_badge.dart';
import '../../design_system/widget/app_supporting_items.dart';
import '../../widget/business/finance/finance_activity_row.dart';
import '../../widget/business/finance/finance_summary_row.dart';
import 'investment_view_model.dart';

String investmentAmount(int minorUnits) =>
    '¥${Money(minorUnits: minorUnits).format()}';

String holdingQuantity(PricedHolding row) =>
    '${formatQuantity(row.holding.quantity)} ${row.key.venue.quantityUnit}';

String quoteDate(InvestmentQuote quote) {
  final trade = quote.basis == QuoteBasis.latest;
  final date = trade
      ? quote.time.toUtc().add(const Duration(hours: 8))
      : quote.time;
  return trade ? formatDateTimeLabel(date) : formatDateLabel(date);
}

IconData investmentActivityIcon(InvestmentKind kind) => switch (kind) {
  InvestmentKind.opening => RemixIcons.funds_line,
  InvestmentKind.buy => RemixIcons.login_box_line,
  InvestmentKind.sell => RemixIcons.logout_box_r_line,
  InvestmentKind.dividend => RemixIcons.hand_coin_line,
  InvestmentKind.interest => RemixIcons.percent_line,
  InvestmentKind.rights => RemixIcons.login_box_line,
  InvestmentKind.bonus => RemixIcons.funds_line,
  InvestmentKind.holdingFee => RemixIcons.bill_line,
};

class InvestmentHoldingRow extends StatelessWidget {
  const InvestmentHoldingRow({
    required this.row,
    required this.onTap,
    super.key,
  });
  final PricedHolding row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FinanceSummaryRow(
    onTap: onTap,
    presentation: FinanceSummaryRowPresentation(
      id: row.product.id,
      title: row.product.name,
      amount: row.value ?? Money(minorUnits: row.holding.cost),
      amountLabel: row.value == null ? '暂无报价' : '¥${row.value!.format()}',
      status: AppStatusBadgePresentation(
        label: row.value == null ? '未估值' : '参考市值',
        tone: row.value == null ? AppStatusTone.warning : AppStatusTone.neutral,
      ),
      showChevron: true,
      supportingTexts: [
        AppSupportingText(
          '${row.key.venue.label} ${row.product.code}'.trimRight(),
        ),
        AppSupportingText(holdingQuantity(row)),
        AppSupportingText('成本 ${investmentAmount(row.holding.cost)}'),
        if (row.quote case final quote?) ...[
          AppSupportingText('${quote.basis.label} ${quote.price}'),
          AppSupportingText(quoteDate(quote)),
          AppSupportingText(quote.source),
        ],
      ],
    ),
  );
}

class InvestmentActivityRow extends StatelessWidget {
  const InvestmentActivityRow({
    required this.event,
    this.onTap,
    this.onRemove,
    super.key,
  });
  final InvestmentEvent event;
  final VoidCallback? onTap;
  final Future<void> Function()? onRemove;

  @override
  Widget build(BuildContext context) {
    final time = MaterialLocalizations.of(context).formatTimeOfDay(
      TimeOfDay.fromDateTime(event.time),
      alwaysUse24HourFormat: true,
    );
    final row = FinanceActivityRow(
      label: event.venue.operationLabel(event.kind),
      occurredAt: event.time,
      amountLabel: switch (event.kind) {
        InvestmentKind.bonus => '+${formatQuantity(event.quantity)} 股',
        InvestmentKind.holdingFee => '-${investmentAmount(event.fee)}',
        _ => investmentAmount(event.amount),
      },
      icon: investmentActivityIcon(event.kind),
      supportingText: [
        time,
        if (event.kind.usesTradeTerms)
          '${formatQuantity(event.quantity)} ${event.venue.quantityUnit}',
        if (event.fee > 0 && event.kind != InvestmentKind.holdingFee)
          '费用 ${investmentAmount(event.fee)}',
        ?event.note,
      ].join('  '),
      onTap: onTap,
    );
    if (onRemove == null) return row;
    return AppSwipeAction(
      dismissibleKey: ValueKey('investment-activity-${event.id}'),
      label: '删除',
      icon: RemixIcons.delete_bin_line,
      tone: AppSwipeActionTone.danger,
      onTriggered: onRemove!,
      child: row,
    );
  }
}
