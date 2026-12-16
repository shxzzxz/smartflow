import '../presentation/investment_cost_price.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/investment/investment_query_api.dart';
import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money_formatter.dart';
import '../presentation/investment_quote_description.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/motion.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/feature/shared/widget/finance/adaptive_money_text.dart';
import '../presentation/investment_labels.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

class InvestmentPlatformCard extends StatelessWidget {
  const InvestmentPlatformCard({
    required this.platform,
    required this.marketValue,
    required this.baseCurrency,
    required this.holdings,
    required this.collapsed,
    required this.onToggleCollapsed,
    required this.onHoldingTap,
    this.trailing,
    super.key,
  });

  final InvestmentPlatformSummary platform;
  final Money? marketValue;
  final Currency baseCurrency;
  final List<ValuedHolding> holdings;
  final bool collapsed;
  final VoidCallback onToggleCollapsed;
  final ValueChanged<HoldingKey> onHoldingTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final styles = context.appTextStyles;
    return AppListSection(
      children: [
        Row(
          children: [
            Expanded(
              child: Semantics(
                button: true,
                expanded: !collapsed,
                child: InkWell(
                  onTap: onToggleCollapsed,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.space12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            platform.name,
                            style: styles.groupTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space8),
                        Expanded(
                          child: Tooltip(
                            message: '持仓市值 · ${baseCurrency.code}',
                            child: Text(
                              '${marketValue?.format() ?? '待估'} ${baseCurrency.code}',
                              style: context.financeTextStyles.amountList,
                              textAlign: TextAlign.end,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space4),
                        AnimatedRotation(
                          turns: collapsed ? -0.25 : 0,
                          duration: AppMotion.durationFast,
                          child: Icon(
                            RemixIcons.arrow_down_s_line,
                            size: AppSpacing.space18,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ?trailing,
          ],
        ),
        if (!collapsed) ...[
          if (holdings.isEmpty)
            const AppEmptyState(
              title: '暂无持仓',
              message: '可登记期初或零期初持仓。',
              layout: AppEmptyStateLayout.inline,
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space12,
                vertical: AppSpacing.space8,
              ),
              child: _HoldingColumns(
                first: Text('产品 / 代码', style: styles.listSupporting),
                second: Text(
                  '实时 / 成本',
                  style: styles.listSupporting,
                  textAlign: TextAlign.end,
                ),
                third: Text(
                  '市值 / 数量',
                  style: styles.listSupporting,
                  textAlign: TextAlign.end,
                ),
              ),
            ),
            for (final historical in [false, true]) ...[
              if (historical && holdings.any((h) => h.holding.quantity == 0))
                const Padding(
                  padding: EdgeInsets.all(AppSpacing.space12),
                  child: AppSectionHeader(title: '历史持仓'),
                ),
              for (final holding in holdings.where(
                (h) => (h.holding.quantity == 0) == historical,
              ))
                _HoldingRow(
                  holding: holding,
                  onTap: () => onHoldingTap(holding.holding.key),
                ),
            ],
          ],
        ],
      ],
    );
  }
}

/// Shared column proportions keep headings and both data lines aligned.
class _HoldingColumns extends StatelessWidget {
  const _HoldingColumns({
    required this.first,
    required this.second,
    required this.third,
  });

  final Widget first;
  final Widget second;
  final Widget third;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(flex: 3, child: first),
      const SizedBox(width: AppSpacing.space8),
      Expanded(flex: 2, child: second),
      const SizedBox(width: AppSpacing.space8),
      Expanded(flex: 2, child: third),
    ],
  );
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({required this.holding, required this.onTap});

  final ValuedHolding holding;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final styles = context.appTextStyles;
    final quote = holding.quote;
    final price =
        quote?.price.price.toString() ??
        (holding.holding.quantity == 0 ? '—' : '待估');
    final costPrice = investmentCostPrice(
      holding,
    ).replaceFirst(RegExp(r'\.?0+$'), '');
    final currency = holding.product.currency.code;
    final unit = holding.product.kind == InvestmentProductKind.stock
        ? '股'
        : '份';
    final quantity = '${investmentQuantity(holding.holding.quantity)} $unit';
    final code = '${holding.product.code} · $currency';
    final venue = holding.product.kind == InvestmentProductKind.fund
        ? holding.holding.key.venue == HoldingVenue.exchange
              ? ' · 场内'
              : ' · 场外'
        : '';
    final quoteDescription = quote == null
        ? '行情暂缺'
        : '${investmentQuoteDescription(quote)}${holding.quoteFailed ? ' · 刷新失败，保留已有报价' : ''}';

    Widget text(
      String value,
      TextStyle style, {
      bool numeric = false,
      String? tooltip,
    }) => Tooltip(
      message: tooltip ?? value,
      child: Text(
        value,
        style: style,
        textAlign: numeric ? TextAlign.end : TextAlign.start,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );

    return Semantics(
      button: true,
      label:
          '${holding.product.name}，${holding.product.code}，$currency，$quoteDescription',
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space12),
          child: Column(
            children: [
              _HoldingColumns(
                first: text(holding.product.name, styles.listTitle),
                second: text(
                  price,
                  context.financeTextStyles.amountList,
                  numeric: true,
                  tooltip: '$price $currency · $quoteDescription',
                ),
                third: holding.value == null
                    ? text(
                        '待估',
                        context.financeTextStyles.amountList,
                        numeric: true,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) => Tooltip(
                          message: '${holding.value!.format()} $currency',
                          child: AdaptiveMoneyText(
                            preciseText: holding.value!.format(),
                            compactText: formatMoney(
                              holding.value!,
                              style: MoneyFormatStyle.compact,
                            ),
                            style: context.financeTextStyles.amountList,
                            fallbackStyle: context.financeTextStyles.amountList,
                            maxWidth: constraints.maxWidth,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: AppSpacing.space4),
              _HoldingColumns(
                first: text('$code$venue', styles.listSupporting),
                second: text(
                  costPrice,
                  styles.listSupporting,
                  numeric: true,
                  tooltip: '成本单价 $costPrice $currency',
                ),
                third: text(quantity, styles.listSupporting, numeric: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
