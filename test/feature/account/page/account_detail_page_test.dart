// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/application/investment/quote_query.dart';
import 'package:smartflow/feature/investment/investment_page.dart';
import 'package:smartflow/feature/investment/investment_activity_form_page.dart';
import 'package:smartflow/feature/investment/investment_view_model.dart';
import 'package:smartflow/widget/business/finance/finance_activity_row.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/app_swipe_action.dart';
import 'package:smartflow/feature/account/page/account_bills_page.dart';
import 'package:smartflow/feature/account/page/account_detail_page.dart';
import 'package:smartflow/feature/account/page/account_installments_page.dart';
import 'package:smartflow/feature/account/view_model/account_detail_view_model.dart';
import 'package:smartflow/feature/account/view_model/account_transactions_view_model.dart';
import 'package:smartflow/feature/account/view_model/account_view.dart';
import 'package:smartflow/feature/account/view_model/account_views_provider.dart';
import 'package:smartflow/feature/credit/provider/bill_query_providers.dart';
import 'package:smartflow/feature/credit/provider/installment_query_providers.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import 'package:smartflow/widget/business/finance/finance_tone.dart';
import 'package:smartflow/widget/business/transaction/transaction_row.dart';

void main() {
  testWidgets(
    'investment overview previews two holdings; activities only open for the selected holding',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(420, 1000));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final account = _account(kind: AccountProfileKind.investment);
      final events = <InvestmentEvent>[
        for (var i = 1; i <= 4; i++)
          (
            id: 'open-$i',
            book: 'b',
            product: '$i',
            venue: InvestmentVenue.usa,
            kind: InvestmentKind.opening,
            time: DateTime(2025, 1, i),
            quantity: i == 3 ? 0 : 1000000,
            amount: i == 3 ? 0 : 1200,
            fee: 0,
            note: null,
          ),
        (
          id: 'sell',
          book: 'b',
          product: '4',
          venue: InvestmentVenue.usa,
          kind: InvestmentKind.sell,
          time: DateTime(2025, 2),
          quantity: 1000000,
          amount: 1400,
          fee: 0,
          note: null,
        ),
        (
          id: 'interest',
          book: 'b',
          product: '5',
          venue: InvestmentVenue.usa,
          kind: InvestmentKind.interest,
          time: DateTime(2025, 3),
          quantity: 0,
          amount: 100,
          fee: 0,
          note: null,
        ),
      ];
      final InvestmentAccountData data = (
        name: account.name,
        archived: false,
        balance: 5100,
        portfolio: InvestmentPortfolio.replay(events),
        products: {
          for (var i = 1; i <= 5; i++)
            '$i': (id: '$i', name: '产品 $i', code: '', market: 'us'),
        },
      );
      final state = AccountDetailPageState.loaded(
        account: account,
        actions: accountDetailActions(account),
        transactions: const AccountTransactionsState.loaded(
          groups: [],
          hasMore: false,
          isLoadingMore: false,
        ),
        contracts: const AccountContractsState.notApplicable(),
        bills: const AccountBillsState.notApplicable(),
        creditOverview: const AccountCreditOverviewState.notApplicable(),
      );
      final reads = <HoldingKey>[];
      final router = GoRouter(
        initialLocation: '/account/account',
        routes: [
          GoRoute(
            path: '/account/:id',
            builder: (_, state) =>
                AccountDetailPage(accountId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/account/:id/investments',
            builder: (_, state) =>
                InvestmentPage(accountId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/account/:id/investments/new',
            builder: (_, state) =>
                NewHoldingPage(account: state.pathParameters['id']!),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountDetailViewModelProvider(
              account.id,
            ).overrideWith(() => _FixedAccountDetailViewModel(state)),
            investmentAccountProvider(
              account.id,
            ).overrideWith((ref) => Stream.value(data)),
            quoteQueryProvider.overrideWithValue(QuoteQuery([])),
            holdingActivitiesProvider.overrideWith((ref, scope) {
              expect(scope.account, account.id);
              reads.add(scope.holding);
              return Stream.value(
                events
                    .where(
                      (e) =>
                          e.product == scope.holding.product &&
                          e.venue == scope.holding.venue,
                    )
                    .toList(),
              );
            }),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('产品 1'), findsOneWidget);
      expect(find.text('产品 2'), findsOneWidget);
      expect(find.text('产品 3'), findsNothing);
      expect(find.text('账户交易'), findsOneWidget);
      expect(find.text('转账'), findsOneWidget);
      await tester.tap(find.text('新增持仓'));
      await tester.pumpAndSettle();
      expect(find.text('期初持仓'), findsOneWidget);
      expect(find.text('买入'), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(find.byType(FinanceActivityRow), findsNothing);
      expect(reads, isEmpty);
      await tester.tap(find.text('产品 2'));
      await tester.pumpAndSettle();
      expect(find.byType(FinanceActivityRow), findsOneWidget);
      expect(reads.single, (product: '2', venue: InvestmentVenue.usa));
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('查看全部'));
      await tester.pumpAndSettle();
      expect(find.text('产品 3'), findsOneWidget);
      expect(find.text('历史持仓'), findsOneWidget);
      expect(find.byType(FinanceActivityRow), findsNothing);
      expect(reads, hasLength(1));
      await tester.tap(find.text('产品 3'));
      await tester.pumpAndSettle();
      expect(find.text('0 股'), findsOneWidget);
      expect(find.text('¥0.00'), findsWidgets);
      expect(find.text('无当前持仓'), findsNothing);
      expect(find.text('买入'), findsOneWidget);
      expect(find.text('卖出'), findsNothing);
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      for (final (id, count) in [('4', 2), ('5', 1)]) {
        await tester.ensureVisible(find.text('产品 $id'));
        await tester.tap(find.text('产品 $id'));
        await tester.pumpAndSettle();
        expect(find.text('无当前持仓'), findsOneWidget);
        expect(find.byType(FinanceActivityRow), findsNWidgets(count));
        expect(reads.last, (product: id, venue: InvestmentVenue.usa));
        await tester.tap(find.byTooltip('返回'));
        await tester.pumpAndSettle();
      }
    },
  );
  testWidgets(
    'overview limits contracts to two and view all opens the full account list',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final account = _account(kind: AccountProfileKind.loan);
      final contracts = [
        for (var i = 1; i <= 3; i++)
          InstallmentDTO(
            id: 'contract-$i',
            name: '合同 $i',
            liabilityAccountId: account.id,
            installmentType: InstallmentType.disbursement,
            principal: const Money(minorUnits: 100000),
            borrowingDate: DateTime(2026, 1, 1),
            createdAt: DateTime(2026, 1, i),
            status: InstallmentContractStatus.active,
            repaymentProgress: const InstallmentRepaymentProgressDTO(
              completedPeriodCount: 0,
              totalPeriodCount: 1,
              remainingPrincipal: Money(minorUnits: 100000),
              repaid: RepaymentAmountBreakdown.zero,
            ),
            stageTerms: InstallmentContractTerms.singleStage(
              id: 'stage-$i',
              totalPeriods: 1,
              firstDate: DateTime(2026, 2, 1),
              method: InstallmentRepaymentMethod.equalPrincipal,
              accrual: InterestAccrualMethod.monthly,
            ),
          ),
      ];
      final detail = AccountDetailPageState.loaded(
        account: account,
        actions: accountDetailActions(account),
        transactions: const AccountTransactionsState.loaded(
          groups: [],
          hasMore: false,
          isLoadingMore: false,
        ),
        contracts: AccountContractsState.loaded(contracts: contracts),
        bills: const AccountBillsState.loaded(bills: []),
        creditOverview: const AccountCreditOverviewState.notApplicable(),
      );
      final router = GoRouter(
        initialLocation: '/account/account',
        routes: [
          GoRoute(
            path: '/account/:id',
            builder: (_, state) =>
                AccountDetailPage(accountId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/account/:id/installments',
            builder: (_, state) =>
                AccountInstallmentsPage(accountId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/installments/:id',
            builder: (_, state) =>
                Scaffold(body: Text('打开 ${state.pathParameters['id']}')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            accountDetailViewModelProvider(
              account.id,
            ).overrideWith(() => _FixedAccountDetailViewModel(detail)),
            accountViewProvider(
              account.id,
            ).overrideWith((ref) => AsyncData(account)),
            installmentsByAccountProvider(
              account.id,
            ).overrideWith((ref) async => contracts),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('合同 1'), findsOneWidget);
      expect(find.text('合同 2'), findsOneWidget);
      expect(find.text('合同 3'), findsNothing);
      await tester.tap(find.text('查看全部').last);
      await tester.pumpAndSettle();
      expect(find.text('全部分期合同'), findsOneWidget);
      expect(find.text('合同 3'), findsOneWidget);
      await tester.tap(find.text('合同 3'));
      await tester.pumpAndSettle();
      expect(find.text('打开 contract-3'), findsOneWidget);
    },
  );
  testWidgets('shows receivable account actions', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      _app(account: _account(kind: AccountProfileKind.receivable)),
    );

    expect(find.text('记应收'), findsOneWidget);
    expect(find.text('收回'), findsOneWidget);
    expect(find.text('坏账'), findsOneWidget);
    expect(find.text('债务豁免'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows reimbursement account actions without transfer', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(account: _account(kind: AccountProfileKind.reimbursement)),
    );

    expect(find.text('记账'), findsOneWidget);
    expect(find.text('收回'), findsOneWidget);
    expect(find.text('坏账'), findsOneWidget);
    expect(find.text('转账'), findsNothing);
  });

  testWidgets('shows payable account actions', (tester) async {
    await tester.pumpWidget(
      _app(account: _account(kind: AccountProfileKind.payable)),
    );

    expect(find.text('借入'), findsOneWidget);
    expect(find.text('还款'), findsOneWidget);
    expect(find.text('债务豁免'), findsOneWidget);
    expect(find.text('坏账'), findsNothing);
  });

  testWidgets('hides new transaction actions for an archived account', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(account: _account(kind: AccountProfileKind.fund, isArchived: true)),
    );

    expect(find.text('记账'), findsNothing);
    expect(find.text('转账'), findsNothing);
    expect(find.byTooltip('编辑账户'), findsNothing);
    expect(find.byTooltip('归档账户'), findsNothing);
    expect(find.byTooltip('恢复账户'), findsOneWidget);
    expect(find.byTooltip('永久删除账户'), findsOneWidget);

    await tester.tap(find.byTooltip('永久删除账户'));
    await tester.pumpAndSettle();

    expect(find.text('永久删除账户？'), findsOneWidget);
    expect(find.text('账户仅在没有任何业务数据时才能删除。永久删除后无法恢复。'), findsOneWidget);
  });

  testWidgets('toggles page balances from the more menu', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final account = _account(
      kind: AccountProfileKind.fund,
      balanceMinor: 123400,
    );

    await tester.pumpWidget(
      _app(
        account: account,
        transactions: AccountTransactionsState.loaded(
          groups: [
            TransactionDayGroup(
              date: DateTime(2026, 7, 14),
              rows: const [],
              incomeMinor: 0,
              expenseMinor: 0,
              closingBalance: const Money(minorUnits: 87000),
            ),
          ],
          hasMore: false,
          isLoadingMore: false,
        ),
      ),
    );

    expect(find.text('1234.00'), findsOneWidget);
    expect(find.text('余额 '), findsNothing);
    expect(find.text('870'), findsNothing);
    expect(find.byTooltip('归档账户'), findsNothing);

    await tester.tap(find.byTooltip('更多操作'));
    await tester.pumpAndSettle();

    expect(find.text('余额显示'), findsOneWidget);
    expect(find.text('对账'), findsOneWidget);
    expect(find.text('归档账户'), findsOneWidget);

    await tester.tap(find.text('余额显示'));
    await tester.pumpAndSettle();

    expect(find.text('1234.00'), findsOneWidget);
    expect(find.text('870'), findsOneWidget);
    expect(find.text('余额 '), findsOneWidget);

    await tester.tap(find.text('余额显示'));
    await tester.pumpAndSettle();

    expect(find.text('1234.00'), findsOneWidget);
    expect(find.text('870'), findsNothing);
    expect(find.text('余额 '), findsNothing);
  });

  testWidgets('archives an account after confirmation', (tester) async {
    final account = _account(kind: AccountProfileKind.fund);
    final detailState = AccountDetailPageState.loaded(
      account: account,
      actions: accountDetailActions(account),
      transactions: const AccountTransactionsState.loaded(
        groups: [],
        hasMore: false,
        isLoadingMore: false,
      ),
      contracts: const AccountContractsState.notApplicable(),
      bills: const AccountBillsState.notApplicable(),
      creditOverview: const AccountCreditOverviewState.notApplicable(),
    );
    final commandService = _FakeAccountAppService();
    final router = GoRouter(
      initialLocation: '/account/account',
      routes: [
        GoRoute(
          path: '/account',
          builder: (context, state) => const Scaffold(body: Text('账户列表')),
        ),
        GoRoute(
          path: '/account/:id',
          builder: (context, state) =>
              AccountDetailPage(accountId: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountAppServiceProvider.overrideWithValue(commandService),
          accountDetailViewModelProvider(
            account.id,
          ).overrideWith(() => _FixedAccountDetailViewModel(detailState)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );

    expect(find.byTooltip('归档账户'), findsNothing);
    await tester.tap(find.byTooltip('更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('归档账户'));
    await tester.pumpAndSettle();
    expect(find.text('归档账户？'), findsOneWidget);
    expect(find.text('归档后账户将不再用于新交易，历史数据会保留且可以恢复。'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, '归档'));
    await tester.pumpAndSettle();

    expect(commandService.archiveCommands.single.id, account.id);
    expect(find.text('账户列表'), findsOneWidget);
  });

  testWidgets('shows bill view-all action without historical bill button', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _app(
        account: _account(kind: AccountProfileKind.credit),
        bills: [_bill(2026, 7), _bill(2026, 6)],
      ),
    );

    expect(find.text('合同未来欠款'), findsNothing);
    expect(find.text('创建账单'), findsNothing);
    expect(find.text('查看全部'), findsNWidgets(2));
    expect(find.text('2026年07月'), findsOneWidget);
    expect(find.text('2026年06月'), findsOneWidget);
  });

  testWidgets('hides historical bill action when the view model disallows it', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(account: _account(kind: AccountProfileKind.fund)),
    );

    expect(find.text('创建账单'), findsNothing);
    expect(find.text('查看全部'), findsNothing);
  });

  testWidgets('does not calculate available credit before overview loads', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _app(
        account: AccountView(
          id: 'account',
          name: '测试账户',
          kind: AccountProfileKind.credit,
          balance: const Money(minorUnits: 20000),
          iconKey: AccountProfileKind.credit.iconKey,
          isArchived: false,
          creditLimit: const Money(minorUnits: 100000),
          billingDay: 5,
          repaymentDay: 25,
          billingDayToNext: true,
        ),
        creditOverview: const AccountCreditOverviewState.loading(),
      ),
    );

    expect(find.textContaining('800.00'), findsNothing);
  });

  testWidgets('renders the unified account detail card areas', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final account = _account(kind: AccountProfileKind.credit);
    final overview = CreditAccountOverviewReadModel(
      creditAccount: const CreditLiabilityAccountReadModel(
        id: 'credit-extension',
        accountId: 'account',
        kind: CreditLiabilityAccountKind.credit,
        creditLimit: Money(minorUnits: 100000),
        billingDay: 5,
        repaymentDay: 25,
        billingDayToNext: true,
      ),
      liabilityBalance: account.balance,
      availableCredit: const Money(minorUnits: 80000),
      buckets: const CreditDebtBucketsReadModel(
        billDebt: Money(minorUnits: 12000),
        futureContractDebt: Money(minorUnits: 0),
        unattributedDebt: Money(minorUnits: 3000),
      ),
    );

    await tester.pumpWidget(
      _app(
        account: account,
        creditOverview: AccountCreditOverviewState.loaded(overview: overview),
      ),
    );

    expect(find.text('测试账户'), findsOneWidget);
    expect(find.text('信用账户'), findsOneWidget);
    expect(find.text('总欠款'), findsOneWidget);
    expect(find.text('账单欠款'), findsOneWidget);
    expect(find.text('未归属欠款'), findsOneWidget);
    expect(find.textContaining('出账日'), findsOneWidget);
    expect(find.textContaining('还款日'), findsOneWidget);
    expect(find.textContaining('信用额度'), findsOneWidget);
    expect(find.textContaining('剩余额度'), findsOneWidget);
  });

  testWidgets(
    'omits the supporting area when an account has no supporting data',
    (tester) async {
      await tester.pumpWidget(
        _app(account: _account(kind: AccountProfileKind.fund)),
      );

      expect(find.text('资金账户'), findsOneWidget);
      expect(find.text('当前余额'), findsOneWidget);
      expect(find.text('出账日'), findsNothing);
      expect(find.text('还款日'), findsNothing);
      expect(find.text('信用额度'), findsNothing);
      expect(find.text('剩余额度'), findsNothing);
    },
  );

  testWidgets('opens the full bill list from the bill section header', (
    tester,
  ) async {
    final account = _account(kind: AccountProfileKind.credit);
    final detailState = AccountDetailPageState.loaded(
      account: account,
      actions: accountDetailActions(account),
      transactions: const AccountTransactionsState.loaded(
        groups: [],
        hasMore: false,
        isLoadingMore: false,
      ),
      contracts: const AccountContractsState.loaded(contracts: []),
      bills: AccountBillsState.loaded(bills: [_bill(2026, 6), _bill(2026, 7)]),
      creditOverview: const AccountCreditOverviewState.notApplicable(),
    );
    final router = GoRouter(
      initialLocation: '/account/account',
      routes: [
        GoRoute(
          path: '/account/:id',
          builder: (context, state) =>
              AccountDetailPage(accountId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/account/:id/bills',
          builder: (context, state) =>
              AccountBillsPage(accountId: state.pathParameters['id']!),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountDetailViewModelProvider(
            account.id,
          ).overrideWith(() => _FixedAccountDetailViewModel(detailState)),
          accountViewProvider(
            account.id,
          ).overrideWith((ref) => AsyncValue.data(account)),
          billSummariesByAccountProvider(account.id).overrideWith(
            (ref) async => [_bill(2026, 7), _bill(2026, 6), _bill(2026, 5)],
          ),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );

    await tester.tap(find.text('查看全部').first);
    await tester.pumpAndSettle();

    expect(find.text('全部账单'), findsOneWidget);
    expect(find.text('2026年05月'), findsOneWidget);
  });

  testWidgets('keeps swipe-to-edit available in account transactions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final account = _account(kind: AccountProfileKind.fund);
    final detailState = AccountDetailPageState.loaded(
      account: account,
      actions: accountDetailActions(account),
      transactions: AccountTransactionsState.loaded(
        groups: [
          TransactionDayGroup(
            date: DateTime(2026, 7, 14),
            rows: const [
              TransactionRowPresentation(
                transactionId: 'tx-1',
                iconKey: null,
                title: '测试交易',
                subtitle: '08:00',
                amount: AdaptiveMoneyTextPresentation(
                  preciseText: '-10.00',
                  compactText: '-10',
                ),
                amountTone: FinanceTone.expense,
                accountFlow: TransactionAccountFlowPresentation(
                  fallbackLabel: '现金',
                ),
                badges: [],
                canQuickEdit: true,
              ),
            ],
            incomeMinor: 0,
            expenseMinor: 1000,
          ),
        ],
        hasMore: false,
        isLoadingMore: false,
      ),
      contracts: const AccountContractsState.notApplicable(),
      bills: const AccountBillsState.notApplicable(),
      creditOverview: const AccountCreditOverviewState.notApplicable(),
    );
    final router = GoRouter(
      initialLocation: '/account/account',
      routes: [
        GoRoute(
          path: '/account/:id',
          builder: (context, state) =>
              AccountDetailPage(accountId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/transaction/:id/edit',
          builder: (context, state) => const Scaffold(body: Text('编辑交易')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          accountDetailViewModelProvider(
            account.id,
          ).overrideWith(() => _FixedAccountDetailViewModel(detailState)),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );

    expect(find.byType(AppSwipeAction), findsOneWidget);
    await tester.drag(find.byType(TransactionRow), const Offset(240, 0));
    await tester.pumpAndSettle();

    expect(find.text('编辑交易'), findsOneWidget);
  });
}

Widget _app({
  required AccountView account,
  List<BillSummaryReadModel> bills = const [],
  AccountCreditOverviewState creditOverview =
      const AccountCreditOverviewState.notApplicable(),
  AccountTransactionsState transactions = const AccountTransactionsState.loaded(
    groups: [],
    hasMore: false,
    isLoadingMore: false,
  ),
}) {
  final state = AccountDetailPageState.loaded(
    account: account,
    actions: accountDetailActions(account),
    transactions: transactions,
    contracts: const AccountContractsState.loaded(contracts: []),
    bills: AccountBillsState.loaded(bills: bills),
    creditOverview: creditOverview,
  );
  return ProviderScope(
    overrides: [
      accountDetailViewModelProvider(
        account.id,
      ).overrideWith(() => _FixedAccountDetailViewModel(state)),
    ],
    child: MaterialApp(
      theme: AppTheme.light(),
      home: AccountDetailPage(accountId: account.id),
    ),
  );
}

class _FixedAccountDetailViewModel extends AccountDetailViewModel {
  _FixedAccountDetailViewModel(this.fixedState);

  final AccountDetailPageState fixedState;

  @override
  AccountDetailPageState build(String accountId) => fixedState;

  @override
  void loadMoreTransactions() {}
}

class _FakeAccountAppService implements AccountAppService {
  final archiveCommands = <ArchiveAccountCommand>[];

  @override
  Future<Account> createAccount(CreateAccountCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<void> editAccount(EditAccountCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<void> archiveAccount(ArchiveAccountCommand command) async {
    archiveCommands.add(command);
  }

  @override
  Future<void> restoreAccount(RestoreAccountCommand command) async {}

  @override
  Future<void> deleteAccount(DeleteAccountCommand command) async {}
}

BillSummaryReadModel _bill(int year, int month) {
  return BillSummaryReadModel(
    id: 'bill-$year-$month',
    accountId: 'account',
    period: BillPeriod(year: year, month: month),
    status: BillStatus.billed,
    expectedPrincipal: Money.zero(),
    expectedInterest: Money.zero(),
    expectedFee: Money.zero(),
    pendingPrincipal: Money.zero(),
    itemCount: 0,
    overdueItemCount: 0,
  );
}

AccountView _account({
  required AccountProfileKind kind,
  bool isArchived = false,
  int balanceMinor = 0,
}) {
  return AccountView(
    id: 'account',
    name: '测试账户',
    kind: kind,
    balance: Money(minorUnits: balanceMinor),
    iconKey: kind.iconKey,
    isArchived: isArchived,
    creditLimit: kind == AccountProfileKind.credit
        ? const Money(minorUnits: 100000)
        : null,
    billingDay: kind == AccountProfileKind.credit ? 5 : null,
    repaymentDay: kind == AccountProfileKind.credit ? 25 : null,
    billingDayToNext: kind == AccountProfileKind.credit ? true : null,
  );
}
