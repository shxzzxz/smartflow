import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../../design_system/token/spacing.dart';
import '../../../design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/widget/action/app_inline_action_button.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/widget/display/app_detail_summary_card.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import '../../../widget/business/finance/finance_activity_row.dart';
import '../presentation/investment_labels.dart';
import '../view_model/holding_detail_view_model.dart';
import '../presentation/investment_cost_price.dart';
import '../presentation/investment_quote_description.dart';
import 'investment_page.dart';

class HoldingDetailPage extends ConsumerStatefulWidget {
  const HoldingDetailPage({required this.holdingKey, super.key});
  final HoldingKey holdingKey;
  @override
  ConsumerState<HoldingDetailPage> createState() => _HoldingDetailPageState();
}

class _HoldingDetailPageState extends ConsumerState<HoldingDetailPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref
            .read(holdingDetailViewModelProvider(widget.holdingKey).notifier)
            .refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(holdingDetailViewModelProvider(widget.holdingKey));
    final holding = state.detail?.holding;
    final activities = state.detail?.activities ?? const <InvestmentActivity>[];
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: holding?.product.name ?? '持仓详情',
              actions: [
                if (holding != null && !holding.archived)
                  AppPopupMenuButton(
                    tooltip: '管理持仓',
                    icon: RemixIcons.more_line,
                    items: [
                      AppPopupMenuAction(
                        onPressed: () => context.push(
                          '/investment/product/${holding.product.id}/edit',
                        ),
                        label: '更正共用产品资料',
                        icon: RemixIcons.edit_line,
                      ),
                      AppPopupMenuAction(
                        onPressed: () async {
                          if (!await confirmInvestmentAction(
                            context,
                            '归档持仓',
                            '持仓将从常规页面及理财汇总隐藏，并暂停投资活动，可在归档页面恢复。',
                          )) {
                            return;
                          }
                          final outcome = await ref
                              .read(
                                holdingDetailViewModelProvider(
                                  widget.holdingKey,
                                ).notifier,
                              )
                              .archiveHolding(true);
                          if (context.mounted) {
                            showInvestmentOutcome(context, outcome);
                            Navigator.of(context).pop();
                          }
                        },
                        label: '归档持仓',
                        icon: RemixIcons.archive_line,
                      ),
                    ],
                  ),
                AppHeaderIconButton(
                  icon: RemixIcons.refresh_line,
                  tooltip: '刷新行情',
                  onPressed: state.refreshing
                      ? null
                      : () => ref
                            .read(
                              holdingDetailViewModelProvider(
                                widget.holdingKey,
                              ).notifier,
                            )
                            .refresh(),
                ),
              ],
            ),
            if (state.refreshing) const LinearProgressIndicator(),
            if (state.error != null && holding != null)
              AppStatusBanner(
                message: state.error!,
                tone: AppStatusTone.warning,
              ),
            Expanded(
              child: holding == null
                  ? Center(
                      child: Text(
                        state.loading ? '正在读取持仓…' : state.error ?? '持仓不存在',
                      ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space20,
                        AppSpacing.space16,
                        AppSpacing.space20,
                        AppSpacing.space24,
                      ),
                      children: [
                        AppDetailSummaryCard(
                          title:
                              '${holding.product.name} · ${holding.product.currency.code}',
                          style: AppDetailSummaryCardStyle.accent,
                          mainItems: [
                            AppDetailSummaryCardItem(
                              label: '参考市值',
                              value: holding.value?.format() ?? '待估',
                            ),
                            AppDetailSummaryCardItem(
                              label: '当前价格',
                              value:
                                  holding.quote?.price.price.toString() ?? '待估',
                            ),
                            AppDetailSummaryCardItem(
                              label: '持有收益',
                              valueColor:
                                  holding.profit == null ||
                                      holding.profit!.minorUnits == 0
                                  ? null
                                  : holding.profit!.minorUnits > 0
                                  ? Theme.of(
                                      context,
                                    ).extension<AppThemeExtension>()!.income
                                  : Theme.of(
                                      context,
                                    ).extension<AppThemeExtension>()!.expense,
                              value: holding.profit == null
                                  ? '待估'
                                  : '${holding.profit!.minorUnits > 0 ? '+' : ''}${holding.profit!.format()}',
                            ),
                          ],
                          supportingItems: [
                            AppDetailSummaryCardItem(
                              label: '剩余成本',
                              maxLines: 3,
                              value:
                                  '${holding.cost.format()} ${holding.product.currency.code}',
                            ),
                            AppDetailSummaryCardItem(
                              label: '成本单价',
                              maxLines: 3,
                              value: investmentCostPrice(holding),
                            ),
                            AppDetailSummaryCardItem(
                              label: '数量',
                              maxLines: 3,
                              value:
                                  '${investmentQuantity(holding.holding.quantity)} ${holding.product.kind == InvestmentProductKind.stock ? '股' : '份'}',
                            ),
                            AppDetailSummaryCardItem(
                              label: '代码',
                              maxLines: 3,
                              value: holding.product.code,
                            ),
                            AppDetailSummaryCardItem(
                              label: '交易所',
                              value: holding.product.exchange?.label ?? '未填写',
                            ),
                            AppDetailSummaryCardItem(
                              label: '报价口径／来源／时间',
                              value: holding.quote == null
                                  ? '行情暂缺，仍可查动态和记账'
                                  : investmentQuoteDescription(holding.quote!),
                              span: 2,
                              maxLines: 3,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.space16),
                        if (holding.product.exchange == null &&
                            !(holding.product.kind ==
                                    InvestmentProductKind.fund &&
                                holding.holding.key.venue ==
                                    HoldingVenue.offExchange))
                          const AppStatusBanner(
                            message: '请在产品资料中补充交易所，以便自动查询行情。',
                            tone: AppStatusTone.info,
                          ),
                        if (holding.quoteFailed)
                          const AppStatusBanner(
                            message: '行情暂不可用，已有报价按标注时间保留。',
                            tone: AppStatusTone.warning,
                          ),
                        if (holding.archived) ...[
                          const AppStatusBanner(
                            message: '已归档，仅供查阅。恢复后可继续记录投资活动。',
                            tone: AppStatusTone.info,
                          ),
                          TextButton(
                            onPressed: state.detail!.platform.archived
                                ? null
                                : () async {
                                    final outcome = await ref
                                        .read(
                                          holdingDetailViewModelProvider(
                                            widget.holdingKey,
                                          ).notifier,
                                        )
                                        .archiveHolding(false);
                                    if (context.mounted) {
                                      showInvestmentOutcome(context, outcome);
                                    }
                                  },
                            child: const Text('恢复持仓'),
                          ),
                        ] else ...[
                          LayoutBuilder(
                            builder: (context, constraints) => Wrap(
                              spacing: AppSpacing.space8,
                              runSpacing: AppSpacing.space8,
                              children: [
                                for (final kind
                                    in InvestmentActivityKind.values.where(
                                      (k) =>
                                          k != InvestmentActivityKind.opening &&
                                          (holding.product.kind ==
                                                  InvestmentProductKind.stock ||
                                              k !=
                                                      InvestmentActivityKind
                                                          .rights &&
                                                  k !=
                                                      InvestmentActivityKind
                                                          .bonus),
                                    ))
                                  SizedBox(
                                    width:
                                        (constraints.maxWidth -
                                            AppSpacing.space8) /
                                        2,
                                    child: AppInlineActionButton(
                                      icon: _activityIcon(kind),
                                      onPressed:
                                          kind == InvestmentActivityKind.sell &&
                                              holding.holding.quantity <= 0
                                          ? null
                                          : () => context.push(
                                              '${holdingRoute(widget.holdingKey)}/activity/${kind.name}',
                                            ),
                                      label: investmentActivityLabel(
                                        kind,
                                        widget.holdingKey.venue,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.space16),
                        const AppSectionHeader(title: '投资动态'),
                        const SizedBox(height: AppSpacing.space8),
                        AppListSection(
                          children: [
                            if (activities.isEmpty)
                              const AppEmptyState(
                                title: '暂无投资动态',
                                layout: AppEmptyStateLayout.inline,
                              ),
                            for (final a in activities.reversed)
                              Dismissible(
                                key: ValueKey(a.id),
                                direction:
                                    holding.archived ||
                                        a.kind == InvestmentActivityKind.opening
                                    ? DismissDirection.none
                                    : DismissDirection.endToStart,
                                background: Container(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.errorContainer,
                                  alignment: Alignment.centerRight,
                                  child: const Padding(
                                    padding: EdgeInsets.all(AppSpacing.space16),
                                    child: Icon(Icons.delete_outline),
                                  ),
                                ),
                                confirmDismiss: (_) async {
                                  if (!await confirmInvestmentAction(
                                    context,
                                    '删除投资活动',
                                    '将重算持仓成本、后续卖出盈亏及关联账务。若发生超卖，本次操作将回滚。',
                                  )) {
                                    return false;
                                  }
                                  final outcome = await ref
                                      .read(
                                        holdingDetailViewModelProvider(
                                          widget.holdingKey,
                                        ).notifier,
                                      )
                                      .deleteActivity(a);
                                  if (context.mounted) {
                                    showInvestmentOutcome(context, outcome);
                                  }
                                  return false;
                                },
                                child: FinanceActivityRow(
                                  label: investmentActivityLabel(
                                    a.kind,
                                    a.key.venue,
                                  ),
                                  occurredAt: a.occurredAt,
                                  amountLabel:
                                      '${a.amount.format()} ${a.amount.currency.code}',
                                  icon: _activityIcon(a.kind),
                                  supportingText:
                                      '${investmentQuantity(a.quantity)} · 费用 ${a.fee.format()}${a.kind == InvestmentActivityKind.sell ? ' · 结转成本 ${a.carriedCost / a.amount.currency.scale}' : ''}${a.note == null ? '' : ' · ${a.note}'}',
                                  onTap: holding.archived
                                      ? null
                                      : () => context.push(
                                          '/investment/activity/${a.id}/edit',
                                        ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData _activityIcon(InvestmentActivityKind kind) => switch (kind) {
  InvestmentActivityKind.opening => RemixIcons.flag_line,
  InvestmentActivityKind.buy => RemixIcons.add_circle_line,
  InvestmentActivityKind.sell => RemixIcons.indeterminate_circle_line,
  InvestmentActivityKind.dividend => RemixIcons.money_cny_circle_line,
  InvestmentActivityKind.fee => RemixIcons.bill_line,
  InvestmentActivityKind.rights => RemixIcons.stock_line,
  InvestmentActivityKind.bonus => RemixIcons.gift_line,
};
