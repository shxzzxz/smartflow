import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import 'dart:async';

import '../../../helper/book_selection_override.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart' show Override;
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/transaction_view/transaction_view_query_api.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/form/app_form_field.dart';
import 'package:smartflow/domain/orchestration/entity/advance_case.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_error_code.dart';
import 'package:smartflow/domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/feature/shared/provider/tag_providers.dart';
import 'package:smartflow/feature/transaction/page/transaction_detail_page.dart';
import 'package:smartflow/feature/transaction/page/advance_form_page.dart';
import 'package:smartflow/feature/shared/presentation/account_lookup.dart';
import 'package:smartflow/shared/account_profile/account_selection_purpose.dart';
import 'package:smartflow/feature/shared/widget/category/category_avatar.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import '../../../helper/advance_ownership_fixtures.dart';
import '../../../helper/fake_advance_case_repository.dart';

void main() {
  for (final scenario in [
    (BusinessPurpose.debtRepayment, RemixIcons.refund_2_line),
    (BusinessPurpose.borrowing, RemixIcons.hand_coin_line),
    (BusinessPurpose.receivableCollection, RemixIcons.login_box_line),
  ]) {
    testWidgets('renders the ${scenario.$1.name} detail purpose icon', (
      tester,
    ) async {
      final detail = TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'purpose-icon',
        businessPurpose: scenario.$1,
        occurredAt: DateTime(2026, 10, 17),
        primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            testLedgerConfigurationOverride(),
            bookSelectionTestOverride,
            bookListTestOverride,
            _detailContextOverride('purpose-icon', detail),
            accountLookupProvider.overrideWith(
              (ref) => Stream.value(AccountLookup(_accounts)),
            ),
            tagListProvider.overrideWithValue(const AsyncData([])),
            transactionTagIdsProvider(
              'purpose-icon',
            ).overrideWithValue(const AsyncData({})),
          ],
          child: MaterialApp(
            theme: SmartFlowTheme.light(),
            home: const TransactionDetailPage(transactionId: 'purpose-icon'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final icon = find.descendant(
        of: find.byKey(const ValueKey('detail-category-card')),
        matching: find.byIcon(scenario.$2),
      );
      expect(icon, findsOneWidget);
      expect(tester.widget<Icon>(icon).size, 28);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('shows payment and receivable accounts in lending details', (
    tester,
  ) async {
    final detail = TransactionReadModel(
      bookingRates: testBookingRates(),
      id: 'lending',
      businessPurpose: BusinessPurpose.lending,
      occurredAt: DateTime(2026, 10, 17),
      primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      lines: const [
        TransactionLine(
          id: 'paid',
          transactionId: 'lending',
          lineNo: 1,
          role: TransactionRole.settlementOut,
          accountId: 'cash',
          amount: Money(minorUnits: 10000, currency: Currency.cny),
        ),
        TransactionLine(
          id: 'receivable',
          transactionId: 'lending',
          lineNo: 2,
          role: TransactionRole.receivable,
          accountId: 'ordinary-receivable',
          amount: Money(minorUnits: 10000, currency: Currency.cny),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('lending', detail),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(
              AccountLookup({
                ..._accounts,
                'ordinary-receivable': _account(
                  'ordinary-receivable',
                  '借给朋友',
                  subtype: AccountSubtype.receivable,
                  profileKey: 'ledger.receivable',
                  iconKey: 'receivable',
                ),
              }),
            ),
          ),
          tagListProvider.overrideWithValue(const AsyncData([])),
          transactionTagIdsProvider(
            'lending',
          ).overrideWithValue(const AsyncData({})),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(transactionId: 'lending'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('付款账户'), findsOneWidget);
    expect(find.text('现金'), findsOneWidget);
    expect(find.text('应收账户'), findsOneWidget);
    expect(find.text('借给朋友'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('detail-category-card')),
        matching: find.byIcon(RemixIcons.logout_box_r_line),
      ),
      findsOneWidget,
    );
  });

  testWidgets('renders detail state and forwards inline edits', (tester) async {
    final update = _FakeTransactionUpdateAppService();
    final editService = _FakeTransactionEditAppService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('tx-1', _detail()),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
          accountQueryServiceProvider.overrideWith(
            (ref) => _FakeAccountQueryService([
              _accounts['cash']!,
              _accounts['bank']!,
            ]),
          ),
          transactionUpdateAppServiceProvider.overrideWithValue(update),
          transactionEditAppServiceProvider.overrideWithValue(editService),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(transactionId: 'tx-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('交易详情'), findsOneWidget);
    expect(find.text('午餐'), findsOneWidget);
    final categoryIcon = tester.widget<BusinessIcon>(
      find.descendant(
        of: find.byKey(const ValueKey('detail-category-card')),
        matching: find.byType(BusinessIcon),
      ),
    );
    expect(categoryIcon.iconRef, 'meal');
    expect(categoryIcon.size, 28);
    expect(find.text('退款'), findsOneWidget);
    expect(find.text('交易时间'), findsOneWidget);
    expect(find.text('入账时间'), findsOneWidget);

    await tester.tap(find.byTooltip('删除'));
    await tester.pumpAndSettle();
    expect(find.text('此操作将删除整个交易组及其账务记录（包括退款、垫付等子交易），无法恢复。'), findsOneWidget);
    expect(find.textContaining('冲销记录'), findsNothing);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('点击添加备注'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '新的备注');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    expect(update.basicInfoCommands, hasLength(1));
    expect(update.basicInfoCommands.single.transactionId, 'tx-1');
    expect(find.text('备注已更新'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.text('现金'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('account-picker-layout-toggle')),
      findsOneWidget,
    );
    expect(find.text('选择收支账户'), findsNothing);
    expect(find.text('银行卡'), findsOneWidget);

    await tester.tap(find.text('银行卡'));
    await tester.pumpAndSettle();

    final command = editService.expenseCommands.single;
    expect(command.transactionId, 'tx-1');
    expect(command.settlementAllocations!.single.accountId, 'bank');
    expect(
      command.settlementAllocations!.single.amount,
      const Money(minorUnits: 10000, currency: Currency.cny),
    );
    expect(find.text('收支账户已更新'), findsOneWidget);
  });

  testWidgets('shows refund and advance information together', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('tx-advance', _combinedAdvanceDetail()),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
          advanceCaseRepositoryProvider.overrideWithValue(
            FakeAdvanceCaseRepository(const [_advanceCase]),
          ),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(transactionId: 'tx-advance'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('退款金额'), findsOneWidget);
    expect(find.text('垫付详情'), findsOneWidget);
    expect(find.text('已收 40.00 / 应收 100.00'), findsOneWidget);
  });

  testWidgets('shows transfer fee, discount, and actual outflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('transfer', _transferDetail()),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(transactionId: 'transfer'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('detail-transfer-adjustment-row')),
      findsOneWidget,
    );
    expect(find.text('转账调整'), findsOneWidget);
    final summary = tester.widget<Text>(
      find.byKey(const ValueKey('detail-transfer-adjustment-value')),
    );
    expect(
      summary.textSpan?.toPlainText(),
      '手续费 3.00  ·  优惠 2.00  ·  实际扣款 21.00',
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('detail-category-card')),
        matching: find.byIcon(RemixIcons.arrow_left_right_line),
      ),
      findsOneWidget,
    );
  });

  testWidgets(
    'cross-currency transfer detail shows code-prefixed amount without conversion card',
    (tester) async {
      tester.view.physicalSize = const Size(480, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final detail = TransactionReadModel.fromTransaction(
        transaction: Transaction(
          id: 'cross-transfer',
          businessPurpose: BusinessPurpose.transfer,
          occurredAt: DateTime(2026, 1, 1, 8),
          primaryAmount: Money.parse('108', currency: Currency.usd),
          baseAmount: Money.parse('722', currency: Currency.cny),
          bookingRates: BookingRates(Currency.cny, {
            Currency.usd: BookingRates.decodeRate('361/54'),
            Currency.eur: BookingRates.decodeRate('723/100'),
          }),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          sourceKind: SourceKind.manual,
        ),
        createdAt: DateTime(2026, 1, 1, 8, 1),
        lines: [
          TransactionLine(
            id: 'cross-out',
            transactionId: 'cross-transfer',
            lineNo: 1,
            role: TransactionRole.settlementOut,
            accountId: 'cash',
            amount: Money.parse('108', currency: Currency.usd),
            baseAmount: Money.parse('722', currency: Currency.cny),
          ),
          TransactionLine(
            id: 'cross-in',
            transactionId: 'cross-transfer',
            lineNo: 2,
            role: TransactionRole.settlementIn,
            accountId: 'bank',
            amount: Money.parse('100', currency: Currency.eur),
            baseAmount: Money.parse('723', currency: Currency.cny),
          ),
          TransactionLine(
            id: 'cross-gain',
            transactionId: 'cross-transfer',
            lineNo: 3,
            role: TransactionRole.exchangeGain,
            amount: Money.parse('1', currency: Currency.cny),
            baseAmount: Money.parse('1', currency: Currency.cny),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            testLedgerConfigurationOverride(),
            bookSelectionTestOverride,
            bookListTestOverride,
            _detailContextOverride('cross-transfer', detail),
            accountLookupProvider.overrideWith(
              (ref) => Stream.value(AccountLookup(_accounts)),
            ),
          ],
          child: MaterialApp(
            theme: SmartFlowTheme.light(),
            home: const TransactionDetailPage(transactionId: 'cross-transfer'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('detail-category-card')),
          matching: find.text('USD 108.00'),
        ),
        findsOneWidget,
      );
      expect(find.text('100.00 EUR ≈ 723.00 CNY'), findsNothing);
      expect(find.text('108.00 USD ≈ 722.00 CNY'), findsNothing);
      expect(find.text('1 USD = 361/54 CNY'), findsNothing);
      expect(find.text('1 EUR = 723/100 CNY'), findsNothing);
    },
  );

  testWidgets('amortization module opens plan and confirms plan deletion', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final detail = TransactionReadModel(
      bookingRates: testBookingRates(),
      id: 'amortization-entry',
      businessPurpose: BusinessPurpose.transfer,
      occurredAt: DateTime(2026, 10, 17),
      primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      ownership: const TransactionOwnership(
        ownerType: orchestrationAmortizationOwnerType,
        ownerId: 'plan-1',
      ),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride(
            'amortization-entry',
            detail,
            item: AmortizationBusinessActivityItem(
              activityKey: const BusinessActivityKey(
                type: orchestrationAmortizationOwnerType,
                id: 'plan-1',
              ),
              itemKey: const BusinessActivityItemKey(
                type: orchestrationAmortizationOwnerType,
                id: 'plan-1',
              ),
              role: BusinessActivityItemRole.origin,
              occurredAt: detail.occurredAt,
              projections: [
                AmortizationTransactionProjection(
                  transactionId: 'amortization-entry',
                  factKind: AmortizationTransactionFactKind.initial,
                  localCategoryAllocations: const [
                    AccountAmountAllocation(
                      accountId: 'shopping',
                      amount: Money(minorUnits: 10000, currency: Currency.cny),
                    ),
                  ],
                ),
              ],
              kind: AmortizationKind.prepaidExpense,
            ),
            activity: _amortizationActivity(detail),
          ),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
          tagListProvider.overrideWithValue(const AsyncData([])),
          transactionTagIdsProvider(
            'amortization-entry',
          ).overrideWithValue(const AsyncData({})),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(
            transactionId: 'amortization-entry',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('摊销计划'), findsOneWidget);
    expect(find.text('预付费用 · 进行中 · 已确认 1/5'), findsOneWidget);
    expect(find.text('购物'), findsOneWidget);
    expect(find.byType(CategoryAvatar), findsOneWidget);
    expect(find.byIcon(RemixIcons.arrow_left_right_line), findsNothing);
    expect(find.text('退款'), findsOneWidget);
    expect(find.text('终止'), findsOneWidget);
    expect(find.text('编辑'), findsOneWidget);

    await tester.tap(find.byTooltip('删除'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text('此操作将删除整个摊销计划及其全部关联账务交易，无法恢复。'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
  });

  testWidgets(
    'shows category and account breakdowns as compact rows above tags',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 1200));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final router = GoRouter(
        initialLocation: '/transaction/tx-multi',
        routes: [
          GoRoute(
            path: '/transaction/:id',
            builder: (context, state) => TransactionDetailPage(
              transactionId: state.pathParameters['id']!,
            ),
          ),
          GoRoute(
            path: '/transaction/:id/edit',
            builder: (context, state) => const Scaffold(body: Text('交易编辑页')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            testLedgerConfigurationOverride(),
            bookSelectionTestOverride,
            bookListTestOverride,
            _detailContextOverride('tx-multi', _multiDetail()),
            accountLookupProvider.overrideWith(
              (ref) => Stream.value(AccountLookup(_accounts)),
            ),
            accountQueryServiceProvider.overrideWith(
              (ref) => _FakeAccountQueryService([
                _accounts['cash']!,
                _accounts['bank']!,
              ]),
            ),
            tagListProvider.overrideWithValue(const AsyncData([])),
            transactionTagIdsProvider(
              'tx-multi',
            ).overrideWithValue(const AsyncData({})),
          ],
          child: MaterialApp.router(
            theme: SmartFlowTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final categoryCard = find.byKey(const ValueKey('detail-category-card'));
      expect(categoryCard, findsOneWidget);
      expect(
        find.descendant(of: categoryCard, matching: find.text('多分类')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: categoryCard,
          matching: find.byIcon(RemixIcons.layout_grid_line),
        ),
        findsOneWidget,
      );
      expect(find.text('分类构成'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('detail-allocation-card')),
          matching: find.text('午餐'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('detail-allocation-card')),
          matching: find.text('交通'),
        ),
        findsOneWidget,
      );
      expect(find.text('账户构成'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('detail-allocation-card')),
          matching: find.text('现金'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('detail-allocation-card')),
          matching: find.text('银行卡'),
        ),
        findsOneWidget,
      );
      expect(find.text('收支账户'), findsNothing);
      final detailList = tester.widget<ListView>(find.byType(ListView).first);
      final detailChildren =
          (detailList.childrenDelegate as SliverChildListDelegate).children;
      final allocationIndex = detailChildren.indexWhere(
        (child) => child.key == const ValueKey('detail-allocation-card'),
      );
      final tagIndex = detailChildren.indexWhere(
        (child) => child.key == const ValueKey('detail-tag-card'),
      );
      expect(allocationIndex, greaterThanOrEqualTo(0));
      expect(tagIndex, allocationIndex + 2);

      await tester.tap(
        find.byKey(const ValueKey('detail-allocation-row-category')),
      );
      await tester.pumpAndSettle();

      var sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('午餐')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('交通')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('60.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('40.00')),
        findsOneWidget,
      );
      await tester.tap(find.byType(ModalBarrier).last);
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('detail-allocation-row-account')),
      );
      await tester.pumpAndSettle();

      sheet = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheet, matching: find.text('现金')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheet, matching: find.text('银行卡')),
        findsOneWidget,
      );
      await tester.tap(find.byType(ModalBarrier).last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('编辑'));
      await tester.pumpAndSettle();

      expect(find.text('交易编辑页'), findsOneWidget);
    },
  );

  testWidgets('shows icons only when a breakdown has three items', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('tx-many', _multiDetail(many: true)),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
          tagListProvider.overrideWithValue(const AsyncData([])),
          transactionTagIdsProvider(
            'tx-many',
          ).overrideWithValue(const AsyncData({})),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(transactionId: 'tx-many'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final categoryRow = find.byKey(
      const ValueKey('detail-allocation-row-category'),
    );
    final accountRow = find.byKey(
      const ValueKey('detail-allocation-row-account'),
    );
    expect(
      find.descendant(of: categoryRow, matching: find.byType(BusinessIcon)),
      findsNWidgets(3),
    );
    expect(
      find.descendant(of: accountRow, matching: find.byType(BusinessIcon)),
      findsNWidgets(3),
    );
    expect(
      find.descendant(of: categoryRow, matching: find.text('午餐')),
      findsNothing,
    );
    expect(
      find.descendant(of: categoryRow, matching: find.text('交通')),
      findsNothing,
    );
    expect(
      find.descendant(of: categoryRow, matching: find.text('购物')),
      findsNothing,
    );
    expect(
      find.descendant(of: accountRow, matching: find.text('现金')),
      findsNothing,
    );
    expect(
      find.descendant(of: accountRow, matching: find.text('银行卡')),
      findsNothing,
    );
    expect(
      find.descendant(of: accountRow, matching: find.text('信用卡')),
      findsNothing,
    );

    await tester.tap(categoryRow);
    await tester.pumpAndSettle();

    final sheet = find.byType(BottomSheet);
    expect(
      find.descendant(of: sheet, matching: find.text('午餐')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('交通')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: sheet, matching: find.text('购物')),
      findsOneWidget,
    );
  });

  for (final fails in [false, true]) {
    testWidgets(
      'more menu reporting switch ${fails ? 'restores its value after failure' : 'updates after saving'}',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(480, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final details = StreamController<TransactionDetailReadModel>();
        addTearDown(details.close);
        var detail = _detail();
        void emitDetail() {
          details.add(
            TransactionDetailReadModel(
              context: TransactionDetailContext(transaction: detail),
            ),
          );
        }

        emitDetail();
        final save = Completer<void>();
        final update = _FakeTransactionUpdateAppService(
          onReportingFlag: (command) async {
            await save.future;
            if (fails) {
              throw BusinessException(
                LedgerErrorCode.transactionNotEditable,
                message: '交易当前不可编辑',
              );
            }
            detail = _detail(
              isExcludedFromStats:
                  command.isExcludedFromStats ?? detail.isExcludedFromStats,
              isExcludedFromBudget:
                  command.isExcludedFromBudget ?? detail.isExcludedFromBudget,
            );
            emitDetail();
          },
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              testLedgerConfigurationOverride(),
              bookSelectionTestOverride,
              bookListTestOverride,
              transactionDetailReadModelProvider(
                'tx-1',
              ).overrideWith((ref) => details.stream),
              accountLookupProvider.overrideWith(
                (ref) => Stream.value(AccountLookup(_accounts)),
              ),
              tagListProvider.overrideWithValue(const AsyncData([])),
              transactionTagIdsProvider(
                'tx-1',
              ).overrideWithValue(const AsyncData({})),
              transactionUpdateAppServiceProvider.overrideWithValue(update),
            ],
            child: MaterialApp(
              theme: SmartFlowTheme.light(),
              home: const TransactionDetailPage(transactionId: 'tx-1'),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byIcon(RemixIcons.delete_bin_line), findsOneWidget);
        expect(find.byTooltip('更多'), findsOneWidget);
        expect(find.text('不计入收支'), findsNothing);
        await tester.tap(find.byTooltip('更多'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
        final menuItem = find.widgetWithText(MenuItemButton, '不计入收支');
        final menuSwitch = find.descendant(
          of: menuItem,
          matching: find.byType(Switch),
        );
        expect(tester.widget<Switch>(menuSwitch).value, isFalse);

        await tester.tap(menuItem);
        await tester.pumpAndSettle();
        expect(update.reportingFlagCommands, hasLength(1));
        final command = update.reportingFlagCommands.single;
        expect(command.transactionId, 'tx-1');
        expect(command.isExcludedFromStats, isTrue);
        expect(command.isExcludedFromBudget, isNull);
        expect(tester.widget<MenuItemButton>(menuItem).enabled, isFalse);
        expect(tester.widget<Switch>(menuSwitch).onChanged, isNull);
        expect(
          tester
              .widget<AppPlainSwitchRow>(find.byType(AppPlainSwitchRow))
              .enabled,
          isFalse,
        );

        save.complete();
        await tester.pumpAndSettle();
        expect(tester.widget<Switch>(menuSwitch).value, !fails);
        expect(tester.widget<MenuItemButton>(menuItem).enabled, isTrue);
        expect(find.text('不计入收支'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        if (fails) {
          expect(find.textContaining('交易当前不可编辑'), findsOneWidget);
        }
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'child reporting switches show inherited state and are disabled',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(480, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final child = TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'child',
        parentTransactionId: 'parent',
        businessPurpose: BusinessPurpose.refund,
        occurredAt: DateTime(2026, 10, 17),
        primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
      );
      final parent = TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'parent',
        businessPurpose: BusinessPurpose.dailyExpense,
        occurredAt: DateTime(2026, 10, 17),
        primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
        isExcludedFromStats: true,
        isExcludedFromBudget: true,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            testLedgerConfigurationOverride(),
            bookSelectionTestOverride,
            bookListTestOverride,
            _detailContextOverride('child', child, parent: parent),
            accountLookupProvider.overrideWith(
              (ref) => Stream.value(AccountLookup(_accounts)),
            ),
            tagListProvider.overrideWithValue(const AsyncData([])),
            transactionTagIdsProvider(
              'child',
            ).overrideWithValue(const AsyncData({})),
          ],
          child: MaterialApp(
            theme: SmartFlowTheme.light(),
            home: const TransactionDetailPage(transactionId: 'child'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rows = tester
          .widgetList<AppPlainSwitchRow>(find.byType(AppPlainSwitchRow))
          .toList();
      expect(rows, hasLength(1));
      expect(rows.every((row) => row.value && !row.enabled), isTrue);
      expect(find.text('不计入收支'), findsNothing);
      await tester.tap(find.byTooltip('更多'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<MenuItemButton>(
              find.widgetWithText(MenuItemButton, '不计入收支'),
            )
            .enabled,
        isFalse,
      );
      expect(find.text('跟随所属交易组设置'), findsNothing);
      expect(tester.widgetList<Switch>(find.byType(Switch)), hasLength(2));
      expect(
        tester
            .widgetList<Switch>(find.byType(Switch))
            .every((widget) => widget.value && widget.onChanged == null),
        isTrue,
      );
    },
  );

  testWidgets('edits transaction tags from the detail tag row', (tester) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final updateService = _FakeTransactionUpdateAppService();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('tx-1', _detail()),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
          tagListProvider.overrideWithValue(
            const AsyncData([
              TagView(id: 'tag-1', name: '工作', sortOrder: 0, usageCount: 1),
              TagView(id: 'tag-2', name: '旅行', sortOrder: 1, usageCount: 0),
            ]),
          ),
          transactionTagIdsProvider(
            'tx-1',
          ).overrideWithValue(const AsyncData({'tag-1'})),
          transactionUpdateAppServiceProvider.overrideWithValue(updateService),
          transactionEditAppServiceProvider.overrideWithValue(
            _FakeTransactionEditAppService(),
          ),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const TransactionDetailPage(transactionId: 'tx-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppLabel, '工作'), findsOneWidget);
    final tagCard = find.ancestor(
      of: find.text('标签'),
      matching: find.byType(AppSurface),
    );
    expect(tagCard, findsOneWidget);
    expect(
      find.descendant(of: tagCard, matching: find.text('不计入预算')),
      findsOneWidget,
    );
    await tester.tap(find.text('标签'));
    await tester.pumpAndSettle();
    expect(find.text('选择标签'), findsOneWidget);

    await tester.tap(find.text('旅行'));
    await tester.tap(find.widgetWithText(FilledButton, '确定'));
    await tester.pumpAndSettle();

    expect(updateService.tagCommands.single.tagIds, {'tag-1', 'tag-2'});
    expect(find.text('标签已更新'), findsOneWidget);

    await tester.tap(find.text('不计入预算'));
    await tester.pumpAndSettle();
    final reportingCommand = updateService.reportingFlagCommands.single;
    expect(reportingCommand.transactionId, 'tx-1');
    expect(reportingCommand.isExcludedFromBudget, isTrue);
    expect(reportingCommand.isExcludedFromStats, isNull);
  });

  testWidgets('advance date and close switch reset with the form', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final router = GoRouter(
      initialLocation: '/transaction/tx-advance',
      routes: [
        GoRoute(
          path: '/transaction/:id',
          builder: (context, state) =>
              TransactionDetailPage(transactionId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: '/transaction/:id/advance',
          builder: (context, state) => AdvanceFormPage(
            advanceTransactionId: state.pathParameters['id']!,
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          _detailContextOverride('tx-advance', _advanceDetail()),
          transactionDetailProvider(
            'tx-advance',
          ).overrideWith((ref) => Stream.value(_advanceDetail())),
          accountLookupProvider.overrideWith(
            (ref) => Stream.value(AccountLookup(_accounts)),
          ),
          accountsForSelectionPurposeProvider.overrideWith(
            (ref, purpose) => Stream.value(switch (purpose) {
              AccountSelectionPurpose.settlement => [
                _accounts['cash']!,
                _accounts['bank']!,
              ],
              AccountSelectionPurpose.advanceReceivable => [
                _accounts['receivable']!,
              ],
              _ => const <Account>[],
            }),
          ),
          advanceCaseRepositoryProvider.overrideWithValue(
            FakeAdvanceCaseRepository(const [_advanceCase]),
          ),
        ],
        child: MaterialApp.router(
          theme: SmartFlowTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('报销'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('应收：100'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AppControlledFormField<DateTime>,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is AppControlledFormField<bool>,
      ),
      findsOneWidget,
    );
    final settlementCard = find.byKey(
      const ValueKey('advance-settlement-allocations'),
    );
    expect(settlementCard, findsOneWidget);
    expect(
      find.descendant(of: settlementCard, matching: find.text('现金')),
      findsOneWidget,
    );
    expect(
      find.ancestor(of: settlementCard, matching: find.byType(AppFormSection)),
      findsNothing,
    );

    final formPage = find.byType(AdvanceFormPage);
    final formSwitch = find.descendant(
      of: formPage,
      matching: find.byType(Switch),
    );
    final dateText = find.descendant(
      of: formPage,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            RegExp(
              r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$',
            ).hasMatch(widget.data ?? ''),
      ),
    );
    final initialDateText = tester.widget<Text>(dateText).data;

    await tester.tap(formSwitch);
    await tester.pump();
    await tester.tap(find.text('到账时间'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下个月'));
    await tester.pump();
    await tester.tap(
      find.descendant(
        of: find.byType(AppDateTimePickerDialog),
        matching: find.text('1'),
      ),
    );
    await tester.tap(find.widgetWithText(FilledButton, '确定'));
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(formSwitch).value, isFalse);
    expect(tester.widget<Text>(dateText).data, isNot(initialDateText));

    tester
        .state<FormState>(
          find.descendant(of: formPage, matching: find.byType(Form)),
        )
        .reset();
    await tester.pump();

    expect(tester.widget<Switch>(formSwitch).value, isTrue);
    expect(tester.widget<Text>(dateText).data, initialDateText);
  });
}

Override _detailContextOverride(
  String transactionId,
  TransactionReadModel detail, {
  TransactionReadModel? parent,
  BusinessActivityItem? item,
  BusinessActivityReadModel? activity,
}) {
  final ownership = detail.ownership;
  final advanceOwnerId = ownership?.ownerType == orchestrationAdvanceOwnerType
      ? ownership!.ownerId
      : 'advance';
  final resolvedItem =
      item ??
      (detail.businessPurpose == BusinessPurpose.advance
          ? AdvanceBusinessActivityItem(
              activityKey: BusinessActivityKey(
                type: orchestrationAdvanceOwnerType,
                id: advanceOwnerId,
              ),
              itemKey: BusinessActivityItemKey(
                type: orchestrationAdvanceOwnerType,
                id: advanceOwnerId,
              ),
              role: BusinessActivityItemRole.origin,
              occurredAt: detail.occurredAt,
              projections: [
                BusinessActivityItemProjection(transactionId: detail.id),
              ],
              factKind: AdvanceTransactionFactKind.advance,
              scenario: AdvanceScenario.reimbursement,
              trackingMode: AdvanceTrackingMode.itemized,
            )
          : ownership == null
          ? null
          : UnknownBusinessActivityItem(
              activityKey: BusinessActivityKey(
                type: ownership.ownerType,
                id: ownership.ownerId,
              ),
              itemKey: BusinessActivityItemKey.transaction(detail.id),
              occurredAt: detail.occurredAt,
              projections: [
                BusinessActivityItemProjection(transactionId: detail.id),
              ],
            ));
  final resolvedActivity =
      activity ??
      (detail.businessPurpose == BusinessPurpose.advance &&
              detail.advanceSummary != null
          ? _advanceActivity(
              transaction: detail,
              ownerId: advanceOwnerId,
              summary: detail.advanceSummary!,
            )
          : null);
  final context = TransactionDetailContext(
    transaction: detail,
    parentFacts: parent == null
        ? null
        : TransactionParentFacts(
            isExcludedFromStats: parent.isExcludedFromStats,
            isExcludedFromBudget: parent.isExcludedFromBudget,
            isAdvanceClosed: parent.advanceSummary?.isClosed ?? false,
          ),
    businessItem: resolvedItem,
  );
  return transactionDetailReadModelProvider(transactionId).overrideWith(
    (ref) => Stream.value(
      TransactionDetailReadModel(
        context: context,
        businessActivity: resolvedActivity,
      ),
    ),
  );
}

BusinessActivityReadModel _advanceActivity({
  required TransactionReadModel transaction,
  required String ownerId,
  required AdvanceSummary summary,
}) {
  final key = BusinessActivityKey(
    type: orchestrationAdvanceOwnerType,
    id: ownerId,
  );
  final anchor = TransactionReadModel(
    bookingRates: testBookingRates(),
    id: transaction.id,
    businessPurpose: transaction.businessPurpose,
    occurredAt: transaction.occurredAt,
    postedAt: transaction.postedAt,
    primaryAmount: transaction.primaryAmount,
    ownership: TransactionOwnership(
      ownerType: orchestrationAdvanceOwnerType,
      ownerId: ownerId,
    ),
    isExcludedFromStats: transaction.isExcludedFromStats,
    isExcludedFromBudget: transaction.isExcludedFromBudget,
    lines: transaction.lines,
    children: transaction.children,
    advanceSummary: summary,
  );
  return BusinessActivityReadModel.fromCandidate(
    candidate: BusinessActivityCandidate(
      activityKey: key,
      displayTransactionId: anchor.id,
      activityAt: anchor.occurredAt,
    ),
    displayTransaction: anchor,
    summary: AdvanceBusinessActivitySummary(
      scenario: AdvanceScenario.reimbursement,
      trackingMode: AdvanceTrackingMode.itemized,
      outstanding: summary.outstanding,
      isClosed: summary.isClosed,
    ),
  );
}

BusinessActivityReadModel _amortizationActivity(TransactionReadModel detail) {
  final key = const BusinessActivityKey(
    type: orchestrationAmortizationOwnerType,
    id: 'plan-1',
  );
  return BusinessActivityReadModel.fromCandidate(
    candidate: BusinessActivityCandidate(
      activityKey: key,
      displayTransactionId: detail.id,
      activityAt: detail.occurredAt,
    ),
    displayTransaction: detail,
    summary: const AmortizationBusinessActivitySummary(
      kind: AmortizationKind.prepaidExpense,
      status: AmortizationStatus.active,
      originalAmount: Money(minorUnits: 10000, currency: Currency.cny),
      recognizedAmount: Money(minorUnits: 2000, currency: Currency.cny),
      remainingAmount: Money(minorUnits: 8000, currency: Currency.cny),
      postedPeriodCount: 1,
      totalPeriodCount: 5,
      categoryAccountIds: ['shopping'],
    ),
  );
}

class _FakeAccountQueryService implements AccountQueryService {
  _FakeAccountQueryService(this._accounts);

  final List<Account> _accounts;

  @override
  Future<List<Account>> findAccounts(Set<AccountType> types) async {
    return _accounts;
  }

  @override
  Future<Map<String, Account>> findAccountsById() async => {
    for (final account in _accounts) account.id: account,
  };

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

final _accounts = <String, Account>{
  'cash': _account('cash', '现金', iconKey: 'cash'),
  'bank': _account('bank', '银行卡', iconKey: 'account'),
  'receivable': _account(
    'receivable',
    '报销应收',
    subtype: AccountSubtype.receivable,
    profileKey: 'ledger.reimbursement',
    iconKey: 'wallet',
  ),
  'food': _account('food', '午餐', type: AccountType.expense, iconKey: 'meal'),
  'travel': _account(
    'travel',
    '交通',
    type: AccountType.expense,
    iconKey: 'taxi',
  ),
  'shopping': _account(
    'shopping',
    '购物',
    type: AccountType.expense,
    iconKey: 'shopping-bag',
  ),
  'credit-card': _account(
    'credit-card',
    '信用卡',
    type: AccountType.liability,
    iconKey: 'credit-card',
  ),
};

TransactionReadModel _detail({
  bool isExcludedFromStats = false,
  bool isExcludedFromBudget = false,
}) {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'tx-1',
      businessPurpose: BusinessPurpose.dailyExpense,
      occurredAt: DateTime(2026, 1, 1, 8),
      primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      isExcludedFromStats: isExcludedFromStats,
      isExcludedFromBudget: isExcludedFromBudget,
      sourceKind: SourceKind.manual,
    ),
    createdAt: DateTime(2026, 1, 1, 8, 1),
    lines: const [
      TransactionLine(
        id: 'category',
        transactionId: 'tx-1',
        lineNo: 1,
        role: TransactionRole.category,
        accountId: 'food',
        amount: Money(minorUnits: 10000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'settlement',
        transactionId: 'tx-1',
        lineNo: 2,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: Money(minorUnits: 10000, currency: Currency.cny),
      ),
    ],
  );
}

TransactionReadModel _transferDetail() {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'transfer',
      businessPurpose: BusinessPurpose.transfer,
      occurredAt: DateTime(2026, 1, 1, 8),
      primaryAmount: const Money(minorUnits: 2000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
    ),
    createdAt: DateTime(2026, 1, 1, 8, 1),
    lines: const [
      TransactionLine(
        id: 'transfer-out',
        transactionId: 'transfer',
        lineNo: 1,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: Money(minorUnits: 2000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'transfer-in',
        transactionId: 'transfer',
        lineNo: 2,
        role: TransactionRole.settlementIn,
        accountId: 'bank',
        amount: Money(minorUnits: 2000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'transfer-fee',
        transactionId: 'transfer',
        lineNo: 3,
        role: TransactionRole.fee,
        amount: Money(minorUnits: 300, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'transfer-discount',
        transactionId: 'transfer',
        lineNo: 4,
        role: TransactionRole.discount,
        amount: Money(minorUnits: 200, currency: Currency.cny),
      ),
    ],
  );
}

TransactionReadModel _multiDetail({bool many = false}) {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: many ? 'tx-many' : 'tx-multi',
      businessPurpose: BusinessPurpose.dailyExpense,
      occurredAt: DateTime(2026, 1, 1, 8),
      primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
    ),
    createdAt: DateTime(2026, 1, 1, 8, 1),
    lines: many
        ? const [
            TransactionLine(
              id: 'food-line',
              transactionId: 'tx-many',
              lineNo: 1,
              role: TransactionRole.category,
              accountId: 'food',
              amount: Money(minorUnits: 5000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'travel-line',
              transactionId: 'tx-many',
              lineNo: 2,
              role: TransactionRole.category,
              accountId: 'travel',
              amount: Money(minorUnits: 3000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'shopping-line',
              transactionId: 'tx-many',
              lineNo: 3,
              role: TransactionRole.category,
              accountId: 'shopping',
              amount: Money(minorUnits: 2000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'cash-line',
              transactionId: 'tx-many',
              lineNo: 4,
              role: TransactionRole.settlementOut,
              accountId: 'cash',
              amount: Money(minorUnits: 5000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'bank-line',
              transactionId: 'tx-many',
              lineNo: 5,
              role: TransactionRole.settlementOut,
              accountId: 'bank',
              amount: Money(minorUnits: 3000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'credit-card-line',
              transactionId: 'tx-many',
              lineNo: 6,
              role: TransactionRole.settlementOut,
              accountId: 'credit-card',
              amount: Money(minorUnits: 2000, currency: Currency.cny),
            ),
          ]
        : const [
            TransactionLine(
              id: 'food-line',
              transactionId: 'tx-multi',
              lineNo: 1,
              role: TransactionRole.category,
              accountId: 'food',
              amount: Money(minorUnits: 6000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'travel-line',
              transactionId: 'tx-multi',
              lineNo: 2,
              role: TransactionRole.category,
              accountId: 'travel',
              amount: Money(minorUnits: 4000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'cash-line',
              transactionId: 'tx-multi',
              lineNo: 3,
              role: TransactionRole.settlementOut,
              accountId: 'cash',
              amount: Money(minorUnits: 6000, currency: Currency.cny),
            ),
            TransactionLine(
              id: 'bank-line',
              transactionId: 'tx-multi',
              lineNo: 4,
              role: TransactionRole.settlementOut,
              accountId: 'bank',
              amount: Money(minorUnits: 4000, currency: Currency.cny),
            ),
          ],
  );
}

TransactionReadModel _advanceDetail() {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'tx-advance',
      businessPurpose: BusinessPurpose.advance,
      occurredAt: DateTime(2026, 1, 1, 8),
      primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      ownership: advanceOwnership(
        management: AdvanceTrackingMode.itemized,
        ownerId: 'tx-advance',
        scenario: AdvanceScenario.reimbursement,
      ),
      lines: _advanceLines,
    ),
    createdAt: DateTime(2026, 1, 1, 8, 1),
    lines: _advanceLines,
    refundSummary: const RefundSummary(
      refundedTotal: Money(minorUnits: 0, currency: Currency.cny),
      originalCategoryAllocations: [
        AccountAmountAllocation(
          accountId: 'food',
          amount: Money(minorUnits: 10000, currency: Currency.cny),
        ),
      ],
      refundedCategoryAllocations: [],
    ),
    advanceSummary: const AdvanceSummary(
      advanceAmount: Money(minorUnits: 10000, currency: Currency.cny),
      refundedAmount: Money(minorUnits: 0, currency: Currency.cny),
      receivedAmount: Money(minorUnits: 0, currency: Currency.cny),
      gapAmount: Money(minorUnits: 0, currency: Currency.cny),
      outstanding: Money(minorUnits: 10000, currency: Currency.cny),
      isClosed: false,
      advanceRefundedAmount: Money(minorUnits: 0, currency: Currency.cny),
    ),
  );
}

const _advanceCase = AdvanceCase(
  id: 'tx-advance',
  scenario: AdvanceScenario.reimbursement,
  trackingMode: AdvanceTrackingMode.itemized,
  receivableAccountId: 'receivable',
);

TransactionReadModel _combinedAdvanceDetail() {
  final detail = _advanceDetail();
  return detail.copyWith(
    children: [
      TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'refund',
        parentTransactionId: detail.id,
        businessPurpose: BusinessPurpose.refund,
        occurredAt: DateTime(2026, 1, 2, 8),
        primaryAmount: const Money(minorUnits: 2000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        impactsByAccountId: const {},
        lines: const [
          TransactionLine(
            id: 'refund-settlement',
            transactionId: 'refund',
            lineNo: 1,
            role: TransactionRole.settlementIn,
            accountId: 'cash',
            amount: Money(minorUnits: 2000, currency: Currency.cny),
          ),
        ],
      ),
      TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'receipt',
        parentTransactionId: detail.id,
        businessPurpose: BusinessPurpose.advanceCollection,
        occurredAt: DateTime(2026, 1, 3, 8),
        primaryAmount: const Money(minorUnits: 4000, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        impactsByAccountId: const {},
        lines: const [
          TransactionLine(
            id: 'receipt-settlement',
            transactionId: 'receipt',
            lineNo: 1,
            role: TransactionRole.settlementIn,
            accountId: 'cash',
            amount: Money(minorUnits: 4000, currency: Currency.cny),
          ),
        ],
      ),
    ],
    refundSummary: const RefundSummary(
      refundedTotal: Money(minorUnits: 2000, currency: Currency.cny),
      originalCategoryAllocations: [
        AccountAmountAllocation(
          accountId: 'food',
          amount: Money(minorUnits: 10000, currency: Currency.cny),
        ),
      ],
      refundedCategoryAllocations: [],
    ),
    advanceSummary: const AdvanceSummary(
      advanceAmount: Money(minorUnits: 10000, currency: Currency.cny),
      refundedAmount: Money(minorUnits: 2000, currency: Currency.cny),
      receivedAmount: Money(minorUnits: 4000, currency: Currency.cny),
      gapAmount: Money(minorUnits: 0, currency: Currency.cny),
      outstanding: Money(minorUnits: 4000, currency: Currency.cny),
      isClosed: false,
      advanceRefundedAmount: Money(minorUnits: 0, currency: Currency.cny),
    ),
  );
}

Account _account(
  String id,
  String name, {
  AccountType type = AccountType.asset,
  AccountSubtype? subtype,
  String? profileKey,
  String? iconKey,
}) {
  return Account(
    id: id,
    name: name,
    type: type,
    subtype:
        subtype ?? (type == AccountType.asset ? AccountSubtype.fund : null),
    profileKey:
        profileKey ?? (type == AccountType.asset ? 'ledger.fund' : null),
    iconKey: iconKey,
    balance: const Money(minorUnits: 0, currency: Currency.cny),
  );
}

class _FakeTransactionUpdateAppService implements TransactionUpdateAppService {
  _FakeTransactionUpdateAppService({this.onReportingFlag});

  final Future<void> Function(UpdateTransactionReportingFlagCommand)?
  onReportingFlag;
  final reportingFlagCommands = <UpdateTransactionReportingFlagCommand>[];
  final tagCommands = <UpdateTransactionTagsCommand>[];

  @override
  Future<PostedTransactionResult> updateTags(
    UpdateTransactionTagsCommand command,
  ) async {
    tagCommands.add(command);
    return const PostedTransactionResult(transactionId: 'tx-1');
  }

  final basicInfoCommands = <UpdateTransactionBasicInfoCommand>[];

  @override
  Future<PostedTransactionResult> updateBasicInfo(
    UpdateTransactionBasicInfoCommand command,
  ) async {
    basicInfoCommands.add(command);
    return const PostedTransactionResult(transactionId: 'tx-1');
  }

  @override
  Future<PostedTransactionResult> updateReportingFlag(
    UpdateTransactionReportingFlagCommand command,
  ) async {
    reportingFlagCommands.add(command);
    await onReportingFlag?.call(command);
    return PostedTransactionResult(transactionId: command.transactionId);
  }

  @override
  Future<PostedTransactionResult> updateOwnership(
    UpdateTransactionOwnershipCommand command,
  ) {
    throw UnimplementedError();
  }
}

class _FakeTransactionEditAppService implements TransactionEditAppService {
  final expenseCommands = <EditExpenseCommand>[];

  @override
  Future<PostedTransactionResult> editExpense(
    EditExpenseCommand command,
  ) async {
    expenseCommands.add(command);
    return const PostedTransactionResult(transactionId: 'tx-2');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _advanceLines = [
  TransactionLine(
    id: 'advance-category',
    transactionId: 'tx-advance',
    lineNo: 1,
    role: TransactionRole.advanceExpenseCategory,
    accountId: 'food',
    amount: Money(minorUnits: 10000, currency: Currency.cny),
  ),
  TransactionLine(
    id: 'advance-out',
    transactionId: 'tx-advance',
    lineNo: 2,
    role: TransactionRole.settlementOut,
    accountId: 'cash',
    amount: Money(minorUnits: 10000, currency: Currency.cny),
  ),
  TransactionLine(
    id: 'advance-receivable',
    transactionId: 'tx-advance',
    lineNo: 3,
    role: TransactionRole.receivable,
    accountId: 'receivable',
    amount: Money(minorUnits: 10000, currency: Currency.cny),
  ),
];
