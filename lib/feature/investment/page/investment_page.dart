import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../../app/ledger_configuration_provider.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/navigation/app_bottom_navigation_layout_scope.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/investment_labels.dart';
import '../view_model/investment_view_model.dart';
import '../widget/investment_platform_card.dart';

class InvestmentPage extends ConsumerStatefulWidget {
  const InvestmentPage({super.key, this.archived = false});
  final bool archived;
  @override
  ConsumerState<InvestmentPage> createState() => _InvestmentPageState();
}

class _InvestmentPageState extends ConsumerState<InvestmentPage> {
  final _collapsedPlatformIds = <String>{};
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.archived) {
        ref.read(investmentViewModelProvider.notifier).refresh();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(investmentViewModelProvider);
    final portfolio = state.portfolio;
    final platforms =
        portfolio?.snapshot.platforms
            .where(
              (p) => widget.archived
                  ? p.archived ||
                        portfolio.holdings.any(
                          (h) => h.holding.key.platformId == p.id && h.archived,
                        )
                  : !p.archived,
            )
            .toList() ??
        <InvestmentPlatformSummary>[];
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: widget.archived ? '归档理财' : '理财',
              actions: [
                if (!widget.archived)
                  AppHeaderIconButton(
                    icon: RemixIcons.add_line,
                    tooltip: '新增持仓',
                    onPressed: () => context.push('/investment/holding/new'),
                  ),
                if (!widget.archived)
                  AppPopupMenuButton(
                    tooltip: '更多',
                    icon: RemixIcons.more_line,
                    items: [
                      AppPopupMenuAction(
                        label: '刷新行情',
                        icon: RemixIcons.refresh_line,
                        onPressed: state.refreshing
                            ? null
                            : () => ref
                                  .read(investmentViewModelProvider.notifier)
                                  .refresh(),
                      ),
                      AppPopupMenuAction(
                        label: '交易平台管理',
                        icon: RemixIcons.bank_line,
                        onPressed: () => context.push('/investment/platforms'),
                      ),
                      AppPopupMenuAction(
                        label: '新建交易平台',
                        icon: RemixIcons.add_line,
                        onPressed: () =>
                            context.push('/investment/platform/new'),
                      ),
                    ],
                  ),
              ],
            ),
            if (state.refreshing) const LinearProgressIndicator(),
            if (state.error case final error?)
              AppStatusBanner(
                message: error,
                tone: AppStatusTone.warning,
                action: SfButton(
                  onPressed: () =>
                      ref.read(investmentViewModelProvider.notifier).load(),
                  label: '重试',
                  style: const SfButtonStyle.borderless(),
                ),
              ),
            Expanded(
              child: state.loading && portfolio == null
                  ? const Center(child: CircularProgressIndicator())
                  : portfolio == null
                  ? const AppEmptyState(title: '理财数据读取失败', message: '请重试加载。')
                  : ListView(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.space20,
                        AppSpacing.space16,
                        AppSpacing.space20,
                        AppSpacing.space24 +
                            AppBottomNavigationLayoutScope.of(
                              context,
                            ).contentInset,
                      ),
                      children: [
                        if (!widget.archived) ...[
                          AppSummaryCard(
                            title: '理财参考总值',
                            variant: AppSummaryCardVariant.accent,
                            mainItems: [
                              AppSummaryItem(
                                label:
                                    portfolio.baseTotal?.currency.code ??
                                    '参考总值',
                                value: portfolio.baseTotal?.format() ?? '待估',
                              ),
                            ],
                            supportingItems: [
                              for (final entry in portfolio.totals.entries)
                                AppSummaryItem(
                                  label: entry.key.code,
                                  value: entry.value?.format() ?? '待估',
                                ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.space16),
                        ],
                        if (platforms.isEmpty)
                          AppEmptyState(
                            icon: Icon(
                              widget.archived
                                  ? RemixIcons.archive_line
                                  : RemixIcons.stock_line,
                            ),
                            title: widget.archived ? '暂无归档理财' : '暂无交易平台',
                            message: widget.archived
                                ? '已归档的平台和持仓会显示在这里。'
                                : '添加交易平台后，登记期初持仓或记录投资活动。',
                            action: widget.archived
                                ? null
                                : SfButton(
                                    onPressed: () => context.push(
                                      '/investment/platform/new',
                                    ),
                                    label: '新建交易平台',
                                    leading: const Icon(RemixIcons.add_line),
                                    style: const SfButtonStyle.borderless(),
                                  ),
                          ),
                        for (final platform in platforms)
                          _platform(context, portfolio, platform),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _platform(
    BuildContext context,
    InvestmentPortfolio portfolio,
    InvestmentPlatformSummary p,
  ) {
    final all = portfolio.holdings.where(
      (h) => h.holding.key.platformId == p.id,
    );
    final holdings = all
        .where((h) => widget.archived ? h.archived : !h.archived)
        .toList();
    if (widget.archived && !p.archived && holdings.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.space16),
      child: InvestmentPlatformCard(
        platform: p,
        marketValue: (widget.archived
            ? portfolio.archivedPlatformMarketValues
            : portfolio.platformMarketValues)[p.id],
        baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
        holdings: holdings,
        collapsed: _collapsedPlatformIds.contains(p.id),
        onToggleCollapsed: () => setState(() {
          if (!_collapsedPlatformIds.add(p.id)) {
            _collapsedPlatformIds.remove(p.id);
          }
        }),
        onHoldingTap: (key) => context.push(holdingRoute(key)),
      ),
    );
  }
}

Future<bool> confirmInvestmentAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          SfButton(
            onPressed: () => Navigator.pop(context, false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            onPressed: () => Navigator.pop(context, true),
            label: '确认',
            style: const SfButtonStyle.borderless(
              colors: SfButtonDefaults.danger,
            ),
          ),
        ],
      ),
    ) ??
    false;

void showInvestmentOutcome(
  BuildContext context,
  UiActionOutcome<void> outcome,
) {
  if (outcome case UiActionFailure(:final error)) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.message)));
  }
}
