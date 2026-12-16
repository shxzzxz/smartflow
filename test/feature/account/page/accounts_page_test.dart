import 'package:smartflow/core/money/currency.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import '../../../helper/asset_view_dependencies.dart';
// ignore_for_file: riverpod_lint/scoped_providers_should_specify_dependencies

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/analytics/analytics_query_api.dart';
import 'package:smartflow/application/analytics/analytics_command_api.dart';
import 'package:smartflow/application/shared/asset_section_collapse_store.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/feature/account/page/account_form_page.dart';
import 'package:smartflow/feature/account/page/accounts_page.dart';
import 'package:smartflow/feature/account/presentation/account_creation_presets.dart';
import 'package:smartflow/feature/account/view_model/account_view.dart';
import 'package:smartflow/feature/account/view_model/account_views_provider.dart';
import 'package:smartflow/feature/account/widget/asset_account_sections.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon_bubble.dart';

void main() {
  testWidgets('renders application group values with a zero foreign account', (
    tester,
  ) async {
    const zeroJpy = AccountView(
      id: 'jpy',
      name: '日元',
      kind: AccountProfileKind.fund,
      balance: Money(minorUnits: 0, currency: Currency.jpy),
      iconKey: null,
      isArchived: false,
    );
    await tester.pumpWidget(
      _buildAccountsPageApp(
        accounts: [_fundAccount(), zeroJpy],
        statistics: const AssetViewValuation(
          baseCurrency: Currency.cny,
          assets: Money(minorUnits: 12345, currency: Currency.cny),
          liabilities: Money(minorUnits: 0, currency: Currency.cny),
          accountNetValues: {
            'fund-1': Money(minorUnits: 12345, currency: Currency.cny),
            'jpy': Money(minorUnits: 0, currency: Currency.cny),
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final section = tester.widget<AccountSectionCard>(
      find.byType(AccountSectionCard),
    );
    expect(
      section.valuationTotal,
      const Money(minorUnits: 12345, currency: Currency.cny),
    );
    expect(find.text('+123.45'), findsOneWidget);
  });

  testWidgets('shows a signed neutral net amount for each account group', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildAccountsPageApp(accounts: [_fundAccount(), _creditAccount()]),
    );
    await tester.pumpAndSettle();

    final positiveNet = tester.widget<Text>(find.text('+100.00'));
    final negativeNet = tester.widget<Text>(find.text('-50.00'));
    final neutralColor = SmartFlowTheme.light().colorScheme.onSurface;

    expect(positiveNet.style?.color, neutralColor);
    expect(negativeNet.style?.color, neutralColor);
  });

  testWidgets('keeps account rows aligned when supporting text is present', (
    tester,
  ) async {
    await tester.pumpWidget(
      _buildAccountsPageApp(accounts: [_fundAccount(), _creditAccount()]),
    );
    await tester.pumpAndSettle();

    final fundRow = find
        .ancestor(of: find.text('招行储蓄卡'), matching: find.byType(InkWell))
        .first;
    final creditRow = find
        .ancestor(of: find.text('招行信用卡'), matching: find.byType(InkWell))
        .first;
    final supportingText = find.text('出账日 1   还款日 15');
    final creditAmount = find.descendant(
      of: creditRow,
      matching: find.text('50.00'),
    );
    final creditIcon = find.descendant(
      of: creditRow,
      matching: find.byType(BusinessIconBubble),
    );

    expect(
      tester.getSize(creditRow).height,
      closeTo(tester.getSize(fundRow).height, 0.1),
    );
    expect(
      tester.getCenter(creditAmount).dy,
      closeTo(tester.getCenter(creditRow).dy, 1),
    );
    expect(
      tester.getCenter(creditIcon).dy,
      closeTo(tester.getCenter(creditRow).dy, 1),
    );
    expect(
      tester.getTopLeft(supportingText).dx,
      closeTo(tester.getTopLeft(find.text('招行信用卡')).dx, 1),
    );
    expect(find.textContaining('|'), findsNothing);
  });

  testWidgets('keeps a long account amount on one line', (tester) async {
    await tester.pumpWidget(
      _buildAccountsPageApp(accounts: [_largeFundAccount()]),
    );
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.text('9000000000000000.00')).height,
      lessThan(AppSpacing.space24),
    );
  });

  testWidgets('places a group header and its accounts on one surface', (
    tester,
  ) async {
    await tester.pumpWidget(_buildAccountsPageApp(accounts: [_fundAccount()]));
    await tester.pumpAndSettle();

    final groupSurface = find
        .ancestor(of: find.text('资金'), matching: find.byType(AppSurface))
        .first;

    expect(
      find.descendant(of: groupSurface, matching: find.text('招行储蓄卡')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: groupSurface, matching: find.byType(AppSurface)),
      findsNothing,
    );
  });

  testWidgets('shows archived accounts as a compact entry', (tester) async {
    await tester.pumpWidget(
      _buildAccountsPageApp(
        archivedAccounts: [_archivedCreditAccount()],
        groups: const [],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('已归档账户'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('已归档招行信用卡'), findsNothing);
    expect(find.byIcon(RemixIcons.archive_line), findsNothing);
  });

  testWidgets('shows asset and liability amounts in the donut legend', (
    tester,
  ) async {
    await tester.pumpWidget(_buildAccountsPageApp());
    await tester.pumpAndSettle();

    final assetLegend = find.byKey(const ValueKey('asset-balance-legend'));
    final liabilityLegend = find.byKey(
      const ValueKey('liability-balance-legend'),
    );

    expect(find.text('资产占比'), findsNothing);
    expect(find.text('负债占比'), findsNothing);
    expect(
      find.descendant(of: assetLegend, matching: find.text('资产')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: liabilityLegend, matching: find.text('负债')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: assetLegend, matching: find.text('-17.00')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: liabilityLegend, matching: find.text('327.72')),
      findsOneWidget,
    );
  });

  testWidgets('hides asset and liability legend amounts', (tester) async {
    await tester.pumpWidget(_buildAccountsPageApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('隐藏余额'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('asset-balance-legend')),
        matching: find.text('¥ ****'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('liability-balance-legend')),
        matching: find.text('¥ ****'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('hides empty predefined groups without accounts', (tester) async {
    await tester.pumpWidget(_buildAccountsPageApp());
    await tester.pumpAndSettle();

    expect(find.text('还没有账户，点击右上角"+"新建'), findsNothing);
    expect(find.text('资金'), findsNothing);
    expect(find.text('信用'), findsNothing);
    expect(find.byTooltip('折叠全部分组'), findsNothing);
  });

  testWidgets('renders only sections that have accounts', (tester) async {
    await tester.pumpWidget(_buildAccountsPageApp(accounts: [_fundAccount()]));
    await tester.pumpAndSettle();

    expect(find.text('资金'), findsOneWidget);
    expect(find.text('招行储蓄卡'), findsOneWidget);
    expect(find.text('信用'), findsNothing);
  });

  testWidgets('collapses and expands a section on header tap', (tester) async {
    final store = _InMemoryAssetSectionCollapseStore();
    await tester.pumpWidget(
      _buildAccountsPageApp(accounts: [_fundAccount()], collapseStore: store),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('资金'));
    await tester.pumpAndSettle();

    expect(find.text('招行储蓄卡'), findsNothing);
    expect(find.text('资金'), findsOneWidget);
    expect(store.collapsed, {'fund'});

    await tester.tap(find.text('资金'));
    await tester.pumpAndSettle();

    expect(find.text('招行储蓄卡'), findsOneWidget);
    expect(store.collapsed, isEmpty);
  });

  testWidgets('collapse-all button toggles every section', (tester) async {
    final store = _InMemoryAssetSectionCollapseStore();
    await tester.pumpWidget(
      _buildAccountsPageApp(
        accounts: [_fundAccount(), _creditAccount()],
        collapseStore: store,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('折叠全部分组'));
    await tester.pumpAndSettle();

    expect(find.text('招行储蓄卡'), findsNothing);
    expect(find.text('招行信用卡'), findsNothing);
    expect(store.collapsed, {'fund', 'credit'});

    await tester.tap(find.byTooltip('展开全部分组'));
    await tester.pumpAndSettle();

    expect(find.text('招行储蓄卡'), findsOneWidget);
    expect(find.text('招行信用卡'), findsOneWidget);
    expect(store.collapsed, isEmpty);
  });

  testWidgets('restores persisted collapse state', (tester) async {
    final store = _InMemoryAssetSectionCollapseStore()..collapsed = {'fund'};
    await tester.pumpWidget(
      _buildAccountsPageApp(accounts: [_fundAccount()], collapseStore: store),
    );
    await tester.pumpAndSettle();

    expect(find.text('资金'), findsOneWidget);
    expect(find.text('招行储蓄卡'), findsNothing);
  });

  testWidgets(
    'places view selection on the left and group actions on the right',
    (tester) async {
      await tester.pumpWidget(
        _buildAccountsPageApp(accounts: [_fundAccount()]),
      );
      await tester.pumpAndSettle();

      final headerCenter = tester.getCenter(find.byType(AppPageHeader));
      for (final tooltip in ['折叠全部分组', '新建账户', '更多操作']) {
        expect(tester.getSize(find.byTooltip(tooltip)), const Size(36, 36));
      }
      expect(
        tester.getCenter(find.byTooltip('切换视图：默认')).dx,
        lessThan(headerCenter.dx),
      );
      expect(
        tester.getCenter(find.byTooltip('折叠全部分组')).dx,
        greaterThan(headerCenter.dx),
      );
      expect(
        tester.getCenter(find.byTooltip('折叠全部分组')).dx,
        lessThan(tester.getCenter(find.byTooltip('新建账户')).dx),
      );
      expect(
        tester.getCenter(find.byTooltip('新建账户')).dx,
        lessThan(tester.getCenter(find.byTooltip('更多操作')).dx),
      );

      await tester.tap(find.byTooltip('更多操作'));
      await tester.pumpAndSettle();

      expect(find.text('管理视图'), findsOneWidget);
      expect(find.text('管理分组'), findsOneWidget);
      expect(find.text('隐藏余额'), findsOneWidget);
      expect(find.text('编辑当前视图'), findsNothing);
      expect(find.text('复制当前视图'), findsNothing);
    },
  );

  testWidgets('opens grouped account creation choices from add action', (
    tester,
  ) async {
    await tester.pumpWidget(_buildAccountsPageApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('新建账户'));
    await tester.pumpAndSettle();

    expect(find.text('新建账户'), findsNothing);
    for (final id in ['fund', 'credit', 'relations']) {
      expect(find.byKey(ValueKey('app-choice-grid-$id')), findsOneWidget);
    }
    expect(find.text('微信'), findsOneWidget);
    expect(find.text('花呗'), findsOneWidget);
    expect(find.text('报销'), findsOneWidget);
  });

  testWidgets('opens payable account creation for buy-now-pay-later', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/accounts',
      routes: [
        GoRoute(
          path: '/accounts',
          builder: (context, state) => const AccountsPage(),
        ),
        GoRoute(
          path: '/account/new',
          builder: (context, state) => AccountFormPage(
            creationPreset: accountCreationPresetForId(
              state.uri.queryParameters['preset'],
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(_buildAccountsPageApp(router: router));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('新建账户'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(
        const ValueKey('app-choice-grid-item-relations-buy-now-pay-later'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AccountFormPage), findsOneWidget);
    expect(find.text('先享后付'), findsOneWidget);
  });

  testWidgets('starts group sorting after a delayed long press', (
    tester,
  ) async {
    final groupService = _FakeAssetViewAppService();
    await tester.pumpWidget(
      _buildAccountsPageApp(
        groupService: groupService,
        accounts: [_fundAccount(), _creditAccount()],
      ),
    );
    await tester.pumpAndSettle();

    final from = tester.getCenter(find.text('信用'));
    final to = tester.getCenter(find.text('资金'));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(to);
    await gesture.up();
    await tester.pumpAndSettle();

    expect(groupService.reorderedGroupIds, [
      'credit',
      'fund',
      'loan',
      'reimbursement',
    ]);
  });

  testWidgets('starts account sorting after a delayed long press', (
    tester,
  ) async {
    final groupService = _FakeAssetViewAppService();
    await tester.pumpWidget(
      _buildAccountsPageApp(
        accounts: [_fundAccount(), _secondFundAccount()],
        groupService: groupService,
      ),
    );
    await tester.pumpAndSettle();

    final from = tester.getCenter(find.text('招行储蓄卡'));
    final to = tester.getCenter(find.text('另一张储蓄卡'));
    final gesture = await tester.startGesture(from);
    await tester.pump(const Duration(milliseconds: 600));
    await gesture.moveTo(to + const Offset(0, 72));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(groupService.movedCommands.single.orderedAccountIds, [
      'fund-2',
      'fund-1',
    ]);
  });

  testWidgets('creates an account group without using a disposed controller', (
    tester,
  ) async {
    final groupService = _FakeAssetViewAppService();
    await tester.pumpWidget(_buildAccountsPageApp(groupService: groupService));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('更多操作'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('管理分组'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('新建分组'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), '旅行');
    await tester.tap(find.text('确定'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);

    await tester.pumpAndSettle();

    expect(groupService.createdGroupNames, ['旅行']);
    expect(tester.takeException(), isNull);
  });
}

class _InMemoryAssetSectionCollapseStore implements AssetSectionCollapseStore {
  Set<String> collapsed = {};

  @override
  Future<Set<String>> read() async => collapsed;

  @override
  Future<void> save(Set<String> collapsedSectionKeys) async {
    collapsed = collapsedSectionKeys;
  }
}

AccountView _fundAccount() {
  return const AccountView(
    id: 'fund-1',
    name: '招行储蓄卡',
    kind: AccountProfileKind.fund,
    balance: Money(minorUnits: 10000, currency: Currency.cny),
    iconKey: null,
    isArchived: false,
  );
}

AccountView _creditAccount() {
  return const AccountView(
    id: 'credit-1',
    name: '招行信用卡',
    kind: AccountProfileKind.credit,
    balance: Money(minorUnits: 5000, currency: Currency.cny),
    iconKey: null,
    isArchived: false,
    billingDay: 1,
    repaymentDay: 15,
  );
}

AccountView _secondFundAccount() {
  return const AccountView(
    id: 'fund-2',
    name: '另一张储蓄卡',
    kind: AccountProfileKind.fund,
    balance: Money(minorUnits: 20000, currency: Currency.cny),
    iconKey: null,
    isArchived: false,
  );
}

AccountView _largeFundAccount() {
  return const AccountView(
    id: 'fund-large',
    name: '大额资金账户',
    kind: AccountProfileKind.fund,
    balance: Money(minorUnits: 900000000000000000, currency: Currency.cny),
    iconKey: null,
    isArchived: false,
  );
}

AccountView _archivedCreditAccount() {
  return const AccountView(
    id: 'archived-credit-1',
    name: '已归档招行信用卡',
    kind: AccountProfileKind.credit,
    balance: Money(minorUnits: 5000, currency: Currency.cny),
    iconKey: null,
    isArchived: true,
    billingDay: 1,
    repaymentDay: 15,
  );
}

Widget _buildAccountsPageApp({
  List<AccountView> accounts = const [],
  List<AccountView> archivedAccounts = const [],
  List<AssetViewGroup>? groups,
  AssetSectionCollapseStore? collapseStore,
  AssetViewAppService? groupService,
  GoRouter? router,
  AssetViewStatistics? statistics,
}) {
  final viewGroups =
      groups ??
      [
        AssetViewGroup(id: 'fund', name: '资金'),
        AssetViewGroup(id: 'credit', name: '信用'),
        AssetViewGroup(id: 'loan', name: '贷款'),
        AssetViewGroup(id: 'reimbursement', name: '报销'),
      ];
  final allAccounts = [...accounts, ...archivedAccounts];
  final view = AssetView(
    id: AssetView.defaultId,
    name: AssetView.defaultName,
    accountIds: allAccounts.map((account) => account.id),
    groups: viewGroups,
    accountGroupIds: {
      for (final account in allAccounts)
        if (viewGroups.any((group) => group.id == account.kind.name))
          account.id: account.kind.name,
    },
  );
  final queries = FakeAssetViewQueryService(
    views: [view],
    statistics: (_) =>
        statistics ??
        AssetViewValuation(
          baseCurrency: Currency.cny,
          assets: Money(minorUnits: -1700, currency: Currency.cny),
          liabilities: Money(minorUnits: 32772, currency: Currency.cny),
          accountNetValues: {
            for (final account in accounts)
              account.id: account.isLiability
                  ? -account.balance
                  : account.balance,
          },
        ),
  );
  return ProviderScope(
    overrides: [
      testLedgerConfigurationOverride(),
      assetViewQueryServiceProvider.overrideWithValue(queries),
      assetViewAppServiceProvider.overrideWithValue(
        groupService ?? FakeAssetViewAppService(queries),
      ),
      assetViewPreferencesStoreProvider.overrideWithValue(
        MemoryAssetViewPreferences(),
      ),
      bookSelectionTestOverride,
      bookListTestOverride,
      accountViewsProvider.overrideWith((ref) => AsyncValue.data(accounts)),
      archivedAccountViewsProvider.overrideWith(
        (ref) => AsyncValue.data(archivedAccounts),
      ),
      assetSectionCollapseStoreProvider.overrideWith(
        (ref) => collapseStore ?? _InMemoryAssetSectionCollapseStore(),
      ),
      balanceSheetComparisonProvider.overrideWith(
        (ref) => Stream.value(
          const BalanceSheetComparison(
            current: BalanceSheetSnapshot(
              assets: Money(minorUnits: -1700, currency: Currency.cny),
              liabilities: Money(minorUnits: 32772, currency: Currency.cny),
            ),
            previous: BalanceSheetSnapshot(
              assets: Money(minorUnits: -2000, currency: Currency.cny),
              liabilities: Money(minorUnits: 30000, currency: Currency.cny),
            ),
          ),
        ),
      ),
    ],
    child: router == null
        ? MaterialApp(theme: SmartFlowTheme.light(), home: const AccountsPage())
        : MaterialApp.router(
            theme: SmartFlowTheme.light(),
            routerConfig: router,
          ),
  );
}

class _FakeAssetViewAppService implements AssetViewAppService {
  List<String>? reorderedGroupIds;
  String? lastViewId;
  final movedCommands =
      <({String accountId, String? groupId, List<String> orderedAccountIds})>[];
  final createdGroupNames = <String>[];
  @override
  Future<void> createGroup(String viewId, String name) async {
    lastViewId = viewId;
    createdGroupNames.add(name);
  }

  @override
  Future<void> reorderGroups(String viewId, List<String> orderedIds) async {
    lastViewId = viewId;
    reorderedGroupIds = orderedIds;
  }

  @override
  Future<void> moveAccountToGroup(
    String viewId,
    String accountId,
    String? groupId,
    List<String> ids,
  ) async {
    lastViewId = viewId;
    movedCommands.add((
      accountId: accountId,
      groupId: groupId,
      orderedAccountIds: ids,
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
