import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/credit/credit_query_api.dart';
import '../../../application/investment/holding_valuation.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/theme/app_theme_extension.dart';
import '../../../design_system/token/component.dart';
import '../../../design_system/token/radius.dart';
import '../../../design_system/token/spacing.dart';
import '../../../design_system/widget/app_page_header.dart';
import '../../../design_system/widget/app_popup_menu_button.dart';
import '../../../design_system/widget/app_surface.dart';
import '../../../design_system/widget/app_detail_summary_card.dart';
import '../../../design_system/widget/app_inline_action_button.dart';
import '../../../shared/account_profile/account_profile_kind.dart';
import '../../investment/investment_holdings_list.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/widget/business/transaction/transaction_feed.dart';
import '../presentation/account_credit_summary_presentation.dart';
import '../view_model/account_detail_view_model.dart';
import '../view_model/account_transactions_view_model.dart';
import '../view_model/account_view.dart';
import '../widget/account_bill_list.dart';
import '../widget/account_credit_summary_list.dart';
import '../../../design_system/widget/app_scaffold.dart';

class AccountDetailPage extends ConsumerStatefulWidget {
  const AccountDetailPage({required this.accountId, super.key});

  final String accountId;

  @override
  ConsumerState<AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends ConsumerState<AccountDetailPage> {
  bool _showClosingBalance = false;

  @override
  void didUpdateWidget(covariant AccountDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.accountId != widget.accountId) {
      _showClosingBalance = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountId = widget.accountId;
    final state = ref.watch(accountDetailViewModelProvider(accountId));
    final loadedAccount = state is AccountDetailLoaded ? state.account : null;

    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '账户概览',
              actions: [
                if (loadedAccount != null && !loadedAccount.isArchived)
                  AppHeaderIconButton(
                    onPressed: () => context.push('/account/$accountId/edit'),
                    icon: RemixIcons.edit_line,
                    tooltip: '编辑账户',
                  ),
                if (loadedAccount != null && loadedAccount.isArchived)
                  AppHeaderIconButton(
                    onPressed: () => _restore(context),
                    icon: RemixIcons.restart_line,
                    tooltip: '恢复账户',
                  ),
                if (loadedAccount != null && loadedAccount.isArchived)
                  AppHeaderIconButton(
                    onPressed: () => _confirmPermanentDelete(context),
                    icon: RemixIcons.delete_bin_line,
                    tooltip: '永久删除账户',
                  ),
                if (loadedAccount != null)
                  AppPopupMenuButton(
                    tooltip: '更多操作',
                    icon: RemixIcons.more_2_line,
                    items: [
                      AppPopupMenuToggle(
                        label: '余额显示',
                        icon: RemixIcons.eye_line,
                        value: _showClosingBalance,
                        onChanged: (value) {
                          setState(() => _showClosingBalance = value);
                        },
                      ),
                      AppPopupMenuAction(
                        label: '对账',
                        icon: RemixIcons.file_list_3_line,
                        onPressed: () =>
                            context.push('/account/$accountId/reconcile'),
                      ),
                      if (!loadedAccount.isArchived)
                        AppPopupMenuAction(
                          label: '归档账户',
                          icon: RemixIcons.archive_line,
                          onPressed: () => _confirmArchive(context),
                        ),
                    ],
                  ),
              ],
            ),
            Expanded(
              child: switch (state) {
                AccountDetailLoaded(
                  :final account,
                  :final actions,
                  :final transactions,
                  :final contracts,
                  :final bills,
                  :final creditOverview,
                  :final investmentAmounts,
                ) =>
                  _AccountDetailContent(
                    account: account,
                    actions: actions,
                    transactions: transactions,
                    contracts: contracts,
                    bills: bills,
                    creditOverview: creditOverview,
                    investmentAmounts: investmentAmounts,
                    showClosingBalance: _showClosingBalance,
                    onLoadMoreTransactions: () => ref
                        .read(
                          accountDetailViewModelProvider(accountId).notifier,
                        )
                        .loadMoreTransactions(),
                  ),
                AccountDetailNotFound() => const Center(child: Text('账户不存在')),
                AccountDetailError(:final message) => Center(
                  child: Text(message),
                ),
                AccountDetailLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore(BuildContext context) async {
    final outcome = await ref
        .read(accountDetailViewModelProvider(widget.accountId).notifier)
        .restoreAccount();
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess<void>():
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('账户已恢复')));
      case UiActionFailure<void>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmArchive(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('归档账户？'),
          content: const Text('归档后账户将不再用于新交易，历史数据会保留且可以恢复。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('归档'),
            ),
          ],
        );
      },
    );
    if (!context.mounted || confirmed != true) return;

    final outcome = await ref
        .read(accountDetailViewModelProvider(widget.accountId).notifier)
        .archiveAccount();
    if (!context.mounted) return;

    switch (outcome) {
      case UiActionSuccess<void>():
        context.go('/account');
      case UiActionFailure<void>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _confirmPermanentDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final danger =
            Theme.of(dialogContext).extension<AppThemeExtension>()?.danger ??
            Theme.of(dialogContext).colorScheme.error;
        return AlertDialog(
          title: const Text('永久删除账户？'),
          content: const Text('账户仅在没有任何业务数据时才能删除。永久删除后无法恢复。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(foregroundColor: danger),
              child: const Text('永久删除'),
            ),
          ],
        );
      },
    );
    if (!context.mounted || confirmed != true) return;

    final outcome = await ref
        .read(accountDetailViewModelProvider(widget.accountId).notifier)
        .deletePermanently();
    if (!context.mounted) return;

    switch (outcome) {
      case UiActionSuccess<void>():
        context.go('/account');
      case UiActionFailure<void>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

class _AccountDetailContent extends StatelessWidget {
  const _AccountDetailContent({
    required this.investmentAmounts,
    required this.account,
    required this.actions,
    required this.transactions,
    required this.contracts,
    required this.bills,
    required this.creditOverview,
    required this.showClosingBalance,
    required this.onLoadMoreTransactions,
  });

  final AccountView account;
  final InvestmentBookAmounts? investmentAmounts;
  final List<AccountDetailAction> actions;
  final AccountTransactionsState transactions;
  final AccountContractsState contracts;
  final AccountBillsState bills;
  final AccountCreditOverviewState creditOverview;
  final bool showClosingBalance;
  final VoidCallback onLoadMoreTransactions;

  @override
  Widget build(BuildContext context) {
    final showInstallments = account.isCreditLiability;
    final feed = switch (transactions) {
      AccountTransactionsLoaded(
        :final groups,
        :final hasMore,
        :final isLoadingMore,
        :final loadMoreErrorMessage,
      ) =>
        (
          groups: groups,
          hasMore: hasMore,
          isLoadingMore: isLoadingMore,
          loadMoreErrorMessage: loadMoreErrorMessage,
          emptyState: null as Widget?,
        ),
      AccountTransactionsError(:final message) => (
        groups: const <TransactionDayGroup>[],
        hasMore: false,
        isLoadingMore: false,
        loadMoreErrorMessage: null as String?,
        emptyState:
            AppSurface(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.space20),
                    child: Text(message),
                  ),
                )
                as Widget?,
      ),
      AccountTransactionsLoading() => (
        groups: const <TransactionDayGroup>[],
        hasMore: false,
        isLoadingMore: false,
        loadMoreErrorMessage: null as String?,
        emptyState:
            const AppSurface(
                  child: Padding(
                    padding: EdgeInsets.all(AppSpacing.space20),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
                as Widget?,
      ),
    };
    return TransactionFeedScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space12,
        AppSpacing.space8,
        AppSpacing.space12,
        AppSpacing.space20,
      ),
      leading: [
        _AccountInfoSection(
          account: account,
          creditOverview: creditOverview,
          investmentAmounts: investmentAmounts,
        ),
        const SizedBox(height: AppSpacing.space12),
        if (actions.isNotEmpty) _AccountActionBar(actions: actions),
        if (showInstallments) ...[
          const SizedBox(height: AppSpacing.space20),
          _BillSection(accountId: account.id, bills: bills),
          const SizedBox(height: AppSpacing.space20),
          _InstallmentSection(
            accountId: account.id,
            contracts: contracts,
            accountKind: account.kind,
          ),
          const SizedBox(height: AppSpacing.space20),
        ],
        if (account.kind == AccountProfileKind.investment) ...[
          const SizedBox(height: AppSpacing.space20),
          _OverviewSection(
            title: '持仓',
            onViewAll: () => context.push('/account/${account.id}/investments'),
            child: InvestmentHoldingsPreview(account: account.id),
          ),
          const SizedBox(height: AppSpacing.space20),
        ],
        const _OverviewHeader(title: '账户交易'),
      ],
      groups: feed.groups,
      emptyMessage: '暂无账户交易',
      emptyState: feed.emptyState,
      showDailyTotals: false,
      showClosingBalance: showClosingBalance,
      hasMore: feed.hasMore,
      isLoadingMore: feed.isLoadingMore,
      loadMoreErrorMessage: feed.loadMoreErrorMessage,
      onLoadMore: onLoadMoreTransactions,
    );
  }
}

class _AccountInfoSection extends StatelessWidget {
  const _AccountInfoSection({
    required this.investmentAmounts,
    required this.account,
    required this.creditOverview,
  });

  final AccountView account;
  final InvestmentBookAmounts? investmentAmounts;
  final AccountCreditOverviewState creditOverview;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppDetailSummaryCard(
      title: account.name,
      headerTrailing: _AccountTypePill(label: account.kind.label),
      style: AppDetailSummaryCardStyle.accent,
      mainItems: _mainItems(account, creditOverview, colors),
      supportingItems: [
        ..._supportingItems(account, creditOverview),
        if (investmentAmounts case final amounts?) ...[
          AppDetailSummaryCardItem(label: '现金', value: amounts.cash.format()),
          AppDetailSummaryCardItem(label: '持仓成本', value: amounts.cost.format()),
        ],
      ],
    );
  }
}

class _AccountTypePill extends StatelessWidget {
  const _AccountTypePill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.onPrimary.withValues(
          alpha: AppComponentTokens.statusBackgroundOpacity,
        ),
        borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        border: Border.all(color: colors.onPrimary.withValues(alpha: 0.42)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space10,
          vertical: AppSpacing.space6,
        ),
        child: Text(label, style: context.appTextStyles.onPrimaryTinyStrong),
      ),
    );
  }
}

String _balanceTitle(AccountView account) {
  return switch (account.kind) {
    AccountProfileKind.receivable => '当前应收',
    AccountProfileKind.payable => '当前应付',
    AccountProfileKind.credit || AccountProfileKind.loan => '当前欠款',
    AccountProfileKind.prepaidExpense => '预付金额',
    AccountProfileKind.investment => '账面金额',
    AccountProfileKind.deferredIncome => '预收金额',
    AccountProfileKind.fund || AccountProfileKind.reimbursement => '当前余额',
  };
}

List<AppDetailSummaryCardItem> _mainItems(
  AccountView account,
  AccountCreditOverviewState creditOverview,
  ColorScheme colors,
) {
  if (!account.isCreditLiability) {
    return [
      AppDetailSummaryCardItem(
        label: _balanceTitle(account),
        value: account.balance.format(),
        valueColor: account.balance.minorUnits < 0 ? colors.error : null,
      ),
    ];
  }

  final loadedOverview = _loadedCreditOverview(creditOverview);
  return [
    AppDetailSummaryCardItem(
      label: '总欠款',
      value: account.balance.format(),
      valueColor: account.balance.minorUnits < 0 ? colors.error : null,
    ),
    if (loadedOverview != null)
      AppDetailSummaryCardItem(
        label: '账单欠款',
        value: loadedOverview.buckets.billDebt.format(),
      ),
    if (loadedOverview != null)
      AppDetailSummaryCardItem(
        label: '未归属欠款',
        value: loadedOverview.buckets.unattributedDebt.format(),
      ),
  ];
}

List<AppDetailSummaryCardItem> _supportingItems(
  AccountView account,
  AccountCreditOverviewState creditOverview,
) {
  if (!account.isCreditLiability) return const [];
  final loadedOverview = _loadedCreditOverview(creditOverview);
  final items = <AppDetailSummaryCardItem>[];
  if (account.isCredit && account.billingDay != null) {
    items.add(
      AppDetailSummaryCardItem(
        label: '出账日',
        value: _monthlyDay(account.billingDay),
      ),
    );
  }
  if (account.isCredit && account.repaymentDay != null) {
    items.add(
      AppDetailSummaryCardItem(
        label: '还款日',
        value: _monthlyDay(account.repaymentDay),
      ),
    );
  }
  final creditLimit =
      loadedOverview?.creditAccount.creditLimit ?? account.creditLimit;
  if (creditLimit != null) {
    items.add(
      AppDetailSummaryCardItem(label: '信用额度', value: creditLimit.format()),
    );
  }
  final availableCredit = loadedOverview?.availableCredit;
  if (availableCredit != null) {
    items.add(
      AppDetailSummaryCardItem(label: '剩余额度', value: availableCredit.format()),
    );
  }
  return items;
}

CreditAccountOverviewReadModel? _loadedCreditOverview(
  AccountCreditOverviewState creditOverview,
) {
  return creditOverview is AccountCreditOverviewLoaded
      ? creditOverview.overview
      : null;
}

String _monthlyDay(int? day) {
  if (day == null) {
    return '-';
  }
  return '每月${day.toString().padLeft(2, '0')}日';
}

class _AccountActionBar extends StatelessWidget {
  const _AccountActionBar({required this.actions});

  final List<AccountDetailAction> actions;

  @override
  Widget build(BuildContext context) {
    return _ActionRow(
      children: [
        for (final action in actions)
          AppInlineActionButton(
            icon: switch (action.iconKey) {
              'add-line' => RemixIcons.add_line,
              'logout-box-r-line' => RemixIcons.logout_box_r_line,
              'refund-income' => RemixIcons.refund_2_line,
              'money-cny-circle-line' => RemixIcons.money_cny_circle_line,
              'hand-coin-line' => RemixIcons.hand_coin_line,
              'loan' => RemixIcons.bank_line,
              'hand-heart-line' => RemixIcons.hand_heart_line,
              'transfer' => RemixIcons.arrow_left_right_line,
              'calendar-schedule-line' => RemixIcons.calendar_schedule_line,
              _ => RemixIcons.wallet_line,
            },
            label: action.label,
            onPressed: () => context.push(action.route),
          ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppSurface(
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space8,
        vertical: AppSpacing.space6,
      ),
      child: children.length <= 3
          ? Row(
              children: [
                for (var index = 0; index < children.length; index++) ...[
                  Expanded(child: children[index]),
                  if (index < children.length - 1)
                    const SizedBox(width: AppSpacing.space6),
                ],
              ],
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final itemWidth =
                    (constraints.maxWidth - AppSpacing.space6) / 2;
                return Wrap(
                  spacing: AppSpacing.space6,
                  runSpacing: AppSpacing.space6,
                  children: [
                    for (final child in children)
                      SizedBox(width: itemWidth, child: child),
                  ],
                );
              },
            ),
    ),
  );
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({
    required this.title,
    required this.child,
    this.onViewAll,
  });

  final String title;
  final Widget child;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OverviewHeader(title: title, onViewAll: onViewAll),
        child,
      ],
    );
  }
}

class _OverviewHeader extends StatelessWidget {
  const _OverviewHeader({required this.title, this.onViewAll});

  final String title;
  final VoidCallback? onViewAll;

  @override
  Widget build(BuildContext context) {
    final styles = context.appTextStyles;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space4,
        0,
        AppSpacing.space4,
        AppSpacing.space6,
      ),
      child: Row(
        children: [
          Text(title, style: styles.dateSectionTitle),
          const Spacer(),
          if (onViewAll != null)
            InkWell(
              onTap: onViewAll,
              borderRadius: BorderRadius.circular(AppRadius.radiusSm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space4,
                  vertical: AppSpacing.space2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '查看全部',
                      style: styles.listSupporting.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Icon(
                      RemixIcons.arrow_right_s_line,
                      size: AppSpacing.space16,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _BillSection extends StatelessWidget {
  const _BillSection({required this.accountId, required this.bills});

  final String accountId;
  final AccountBillsState bills;

  @override
  Widget build(BuildContext context) {
    return _OverviewSection(
      title: '账单',
      onViewAll: () => context.push('/account/$accountId/bills'),
      child: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (bills) {
      AccountBillsLoaded(:final bills) => AccountBillList(bills: bills),
      AccountBillsError(:final message) => AppSurface(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space12),
          child: Text(message),
        ),
      ),
      AccountBillsLoading() => const AppSurface(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.space20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      AccountBillsNotApplicable() => const SizedBox.shrink(),
    };
  }
}

class _InstallmentSection extends StatelessWidget {
  const _InstallmentSection({
    required this.accountId,
    required this.contracts,
    required this.accountKind,
  });

  final String accountId;
  final AccountContractsState contracts;
  final AccountProfileKind accountKind;

  @override
  Widget build(BuildContext context) {
    return _OverviewSection(
      title: '分期合同',
      onViewAll: () => context.push('/account/$accountId/installments'),
      child: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    return switch (contracts) {
      AccountContractsLoaded(:final contracts) => AccountCreditSummaryList(
        items: [
          for (final contract in contracts.take(2))
            installmentAccountCreditSummary(contract, accountKind: accountKind),
        ],
        emptyMessage: '暂无分期合同',
        onTap: (summary) => context.push('/installments/${summary.id}'),
      ),
      AccountContractsError(:final message) => AppSurface(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space12),
          child: Text(message),
        ),
      ),
      AccountContractsLoading() => const AppSurface(
        child: Padding(
          padding: EdgeInsets.all(AppSpacing.space20),
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      AccountContractsNotApplicable() => const SizedBox.shrink(),
    };
  }
}
