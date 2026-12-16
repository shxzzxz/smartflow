import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';
import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/orchestration/orchestration_command_api.dart';
import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/application/shared/financial_data/observation.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/widget/layout/app_list_divider.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/selection/app_sliding_segmented_control.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/design_system/widget/navigation/app_tab_swipe_region.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';
import 'package:smartflow/feature/shared/provider/book_providers.dart';
import 'package:smartflow/feature/shared/provider/counterparty_providers.dart';
import 'package:smartflow/feature/shared/provider/tag_providers.dart';
import 'package:smartflow/feature/transaction/page/transaction_form_page.dart';
import 'package:smartflow/feature/transaction/presentation/transaction_form_presentation.dart';
import 'package:smartflow/feature/transaction/presentation/transaction_form_prefill.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_account_options.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/transaction_form_view_model.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_allocation_fields.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import 'package:smartflow/feature/shared/widget/category/category_grid_picker.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_amount_input.dart';
import 'package:smartflow/feature/shared/widget/finance/booking_rate_field.dart';
import '../../../helper/fake_counterparty_repository.dart';
import '../../../helper/fake_transaction_tag_repository.dart';
import '../../../helper/sequential_id_generator.dart';
import '../../../helper/test_app_database.dart';

void main() {
  testWidgets(
    'book option selects a form book from a list without management',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        bookSelection: _MultipleBooks.new,
      );
      final bookOption = find.byKey(const ValueKey('transaction-book-option'));
      await tester.tap(bookOption);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      expect(find.text('新增账本'), findsNothing);
      expect(find.text('账本管理'), findsNothing);
      await tester.tap(find.text('旅行'));
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(TransactionFormPage)),
      );
      expect(
        container.read(transactionFormViewModelProvider()).requireValue!.bookId,
        'travel',
      );
      expect(
        container
            .read(bookSelectionViewModelProvider)
            .requireValue
            .currentBook
            .id,
        Book.dailyId,
      );
      expect(
        find.descendant(of: bookOption, matching: find.text('旅行')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'partial screenshot inputs stay intact when switching entry type',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(
        tester,
        service,
        formPage: TransactionFormPage(
          prefill: TransactionFormPrefill(
            occurredAt: DateTime(2026, 3, 4),
            note: '保留的说明',
            reviewMessage: '',
          ),
        ),
      );
      final fields = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      expect(fields.amountController.text, isEmpty);
      expect(fields.noteController.text, '保留的说明');
      fields.amountController.text = '28.50';
      await tester.tap(
        find.descendant(
          of: find.byType(AppPageHeader),
          matching: find.text('收入'),
        ),
      );
      await tester.pumpAndSettle();
      final incomeFields = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      expect(incomeFields.amountController.text, '28.50');
      expect(incomeFields.noteController.text, '保留的说明');
      expect(tester.takeException(), isNull);
    },
  );

  for (final reviewMessage in ['', '可能重复，请核对。']) {
    testWidgets(
      'screenshot prefill stays editable with review message "$reviewMessage"',
      (tester) async {
        final service = _FakeTransactionPostingAppService();
        await _pumpTransactionForm(
          tester,
          service,
          formPage: TransactionFormPage(
            prefill: TransactionFormPrefill(
              amount: Money.parse('12.35', currency: Currency.cny),
              occurredAt: DateTime(2026, 3, 4),
              note: '示例图书',
              reviewMessage: reviewMessage,
              categoryId: 'food',
            ),
          ),
        );
        final fields = tester.widget<TransactionAmountInput>(
          find.byType(TransactionAmountInput),
        );
        expect(fields.amountController.text, '12.35');
        expect(fields.noteController.text, '示例图书');
        expect(
          find.byType(AppStatusBanner),
          reviewMessage.isEmpty ? findsNothing : findsOneWidget,
        );
        expect(find.text('支出账户为空'), findsOneWidget);
        await tester.tap(find.text('完成'));
        await tester.pump();
        expect(find.text('请选择支出账户'), findsOneWidget);
        fields.amountController.text = '14.00';
        fields.noteController.text = '修正后的备注';
        await tester.pump();
        expect(fields.amountController.text, '14.00');
        expect(fields.noteController.text, '修正后的备注');
      },
    );
  }
  testWidgets('keeps transaction modes visible and selectable in the header', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      textScaler: const TextScaler.linear(1.5),
    );

    final header = find.byType(AppPageHeader);
    for (final label in const ['收入', '转账', '往来', '支出']) {
      final tab = find.descendant(of: header, matching: find.text(label));
      expect(tab, findsOneWidget);
      final bounds = tester.getRect(tab);
      final headerBounds = tester.getRect(header);
      expect(headerBounds.contains(bounds.topLeft), isTrue);
      expect(headerBounds.contains(bounds.bottomRight), isTrue);
      await tester.tap(tab);
      await tester.pumpAndSettle();
      final control = tester.widget<AppSlidingSegmentedControl<dynamic>>(
        find.descendant(
          of: header,
          matching: find.byWidgetPredicate(
            (widget) => widget is AppSlidingSegmentedControl,
          ),
        ),
      );
      expect(
        control.segments
            .singleWhere((segment) => segment.value == control.selected)
            .label,
        label,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('swipes modes in header order while retaining form inputs', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      formPage: const TransactionFormPage(
        initialMode: TransactionFormInitialMode.lending,
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TransactionFormPage)),
    );
    final provider = transactionFormViewModelProvider(
      initialMode: TransactionFormMode.lending,
    );
    final initialInput = tester.widget<TransactionAmountInput>(
      find.byType(TransactionAmountInput),
    );
    initialInput.amountController.text = '12.34';
    initialInput.noteController.text = '保留备注';

    Future<void> swipe(double dx, TransactionFormMode expected) async {
      final region = tester.getRect(
        find.byWidgetPredicate((widget) => widget is AppTabSwipeRegion),
      );
      final header = find.byType(AppPageHeader);
      await tester.dragFrom(
        Offset(
          dx > 0 ? region.left + 32 : region.right - 32,
          tester.getBottomLeft(header).dy + 4,
        ),
        Offset(dx, 0),
      );
      await tester.pumpAndSettle();
      expect(container.read(provider).requireValue!.mode, expected);
      final input = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      expect(input.amountController, same(initialInput.amountController));
      expect(input.amountController.text, '12.34');
      expect(input.noteController.text, '保留备注');
      final tabs = tester.widget<AppSlidingSegmentedControl<dynamic>>(
        find.descendant(
          of: header,
          matching: find.byWidgetPredicate(
            (widget) => widget is AppSlidingSegmentedControl,
          ),
        ),
      );
      expect(
        tabs.segments.firstWhere((tab) => tab.value == tabs.selected).label,
        switch (expected) {
          TransactionFormMode.expense => '支出',
          TransactionFormMode.income => '收入',
          TransactionFormMode.transfer => '转账',
          TransactionFormMode.borrowing || TransactionFormMode.lending => '往来',
        },
      );
    }

    for (final mode in [
      TransactionFormMode.transfer,
      TransactionFormMode.income,
      TransactionFormMode.expense,
      TransactionFormMode.expense,
    ]) {
      await swipe(200, mode);
    }
    for (final mode in [
      TransactionFormMode.income,
      TransactionFormMode.transfer,
      TransactionFormMode.lending,
      TransactionFormMode.lending,
    ]) {
      await swipe(-200, mode);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('uses standardized account roles for relations', (tester) async {
    await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

    await tester.tap(find.text('往来'));
    await tester.pumpAndSettle();

    expect(find.text('负债账户'), findsOneWidget);
    expect(find.text('收款账户'), findsOneWidget);
    expect(find.text('借出账户'), findsNothing);
    expect(find.text('借入账户'), findsNothing);
  });

  testWidgets('switches relation copy for lending and deposit scenes', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      fundAccounts: [_account('cash')],
      ordinaryReceivableAccounts: [
        _account('receivable', profileKey: AccountProfileKind.receivable.key),
        _account('deposit', profileKey: AccountProfileKind.receivable.key),
      ],
    );

    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();
    final depositScene = _sceneItem('relations', '押金');
    await tester.ensureVisible(depositScene);
    await tester.tap(depositScene);
    await tester.pumpAndSettle();

    expect(find.text('付款账户'), findsOneWidget);
    expect(find.text('押金账户'), findsOneWidget);
    expect(find.text('应收账户'), findsNothing);
    final swap = find.byKey(const ValueKey('swap-relation-accounts'));
    final divider = find.byType(AppListDivider);
    expect(tester.getCenter(swap), tester.getCenter(divider));
    await tester.tap(swap);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('押金账户')).dy,
      lessThan(tester.getTopLeft(find.text('付款账户')).dy),
    );
    expect(find.text('负债账户'), findsNothing);
    await tester.tap(swap);
    await tester.pumpAndSettle();

    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();
    final lendingScene = _sceneItem('relations', '借出');
    await tester.ensureVisible(lendingScene);
    await tester.tap(lendingScene);
    await tester.pumpAndSettle();

    expect(find.text('付款账户'), findsOneWidget);
    expect(find.text('应收账户'), findsOneWidget);
    expect(find.text('押金账户'), findsNothing);
    expect(
      tester.getTopLeft(find.text('付款账户')).dy,
      lessThan(tester.getTopLeft(find.text('应收账户')).dy),
    );
    await tester.tap(find.text('1'));
    await tester.pump();
    expect(find.text('¥1.00'), findsNWidgets(2));
    await tester.tap(swap);
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('应收账户')).dy,
      lessThan(tester.getTopLeft(find.text('付款账户')).dy),
    );
    expect(find.text('¥1.00'), findsNWidgets(2));
  });

  testWidgets('offers only receivable-profile accounts as expense accounts', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      settlementAccounts: [_account('cash')],
      ordinaryReceivableAccounts: [
        _account('deposit', profileKey: AccountProfileKind.receivable.key),
        _account(
          'reimbursement',
          profileKey: AccountProfileKind.reimbursement.key,
        ),
      ],
    );

    await tester.tap(
      find.byKey(const ValueKey('expense-primary-account-option')),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('account-picker-layout-toggle')),
      findsOneWidget,
    );
    expect(find.text('选择支出账户'), findsNothing);
    expect(find.text('cash'), findsWidgets);
    expect(find.text('deposit'), findsOneWidget);
    expect(find.text('reimbursement'), findsNothing);
  });

  testWidgets('renders on a common Android phone with accessibility text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      themeMode: ThemeMode.dark,
      textScaler: const TextScaler.linear(2),
    );

    expect(find.byType(TransactionAmountInput), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(TransactionFormPage))).brightness,
      Brightness.dark,
    );

    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('app-choice-grid-relations')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('form validator blocks invalid daily expense submit', (
    tester,
  ) async {
    final fakeService = _FakeTransactionPostingAppService();
    await _pumpTransactionForm(tester, fakeService);

    await tester.tap(find.text('完成'));
    await tester.pump();

    expect(find.text('请输入有效金额'), findsOneWidget);
    expect(fakeService.commands, isEmpty);
  });

  testWidgets('submits the latest view-owned amount and note text', (
    tester,
  ) async {
    final fakeService = _FakeTransactionPostingAppService();
    await _pumpTransactionForm(tester, fakeService);

    expect(find.byType(TransactionAmountInput), findsOneWidget);
    await tester.tap(find.text('food'));
    await tester.tap(find.text('1'));
    await tester.pump();
    final noteField = find.byWidgetPredicate(
      (widget) => widget is TextField && !widget.readOnly,
    );
    await tester.enterText(noteField, '午餐');
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    final command = fakeService.commands.single;
    expect(
      command.amount,
      const Money(minorUnits: 100, currency: Currency.cny),
    );
    expect(command.note, '午餐');
  });

  testWidgets(
    'changing an expense account currency clears the amount and rate',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(
        tester,
        service,
        settlementAccounts: [
          _account('usd-cash', currency: Currency.usd),
          _account('eur-cash', currency: Currency.eur),
        ],
        formPage: const TransactionFormPage(initialFromAccountId: 'usd-cash'),
      );

      final amount = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      amount.amountController.text = '10.00';
      await tester.pump();
      await _setBookingRate(tester, find.byType(BookingRateField), '7.1');
      expect(
        tester.widget<BookingRateField>(find.byType(BookingRateField)).pinned,
        BookingRates.decodeRate('71/10'),
      );

      await tester.tap(find.text('usd-cash').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('eur-cash').last);
      await tester.pumpAndSettle();

      expect(amount.amountController.text, isEmpty);
      final rateField = tester.widget<BookingRateField>(
        find.byType(BookingRateField),
      );
      expect(rateField.original.currency, Currency.eur);
      expect(rateField.pinned, isNull);
      expect(rateField.quote, isNull);

      amount.amountController.text = '10';
      await tester.pump();
      await _setBookingRate(tester, find.byType(BookingRateField), '7.5');
      final category = find.text('food');
      await tester.ensureVisible(category);
      await tester.pumpAndSettle();
      await tester.tap(category);
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      final command = service.commands.single;
      expect(command.amount, Money.parse('10', currency: Currency.eur));
      expect(
        command.bookingRates.rateFor(Currency.eur),
        BookingRates.decodeRate('15/2'),
      );
      expect(command.bookingRates.rates.containsKey(Currency.usd), isFalse);
    },
  );

  testWidgets(
    'cross-currency transfer keeps each side amount and rate independent',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(
        tester,
        service,
        settlementAccounts: [
          _account('usd-cash', currency: Currency.usd),
          _account('eur-bank', currency: Currency.eur),
          _account('gbp-bank', currency: Currency.gbp),
        ],
        formPage: const TransactionFormPage(
          initialMode: TransactionFormInitialMode.transfer,
          initialFromAccountId: 'usd-cash',
          initialToAccountId: 'eur-bank',
        ),
      );

      final outgoing = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      outgoing.amountController.text = '108';
      await tester.pump();
      final incoming = find.byKey(const ValueKey('transfer-incoming-amount'));
      await _editFlowAmount(tester, incoming, '100');

      final rates = find.byType(BookingRateField);
      expect(rates, findsNWidgets(2));
      await _setBookingRate(tester, rates.at(0), '7.2');
      await _setBookingRate(tester, rates.at(1), '7.23');
      expect(
        tester.widget<BookingRateField>(rates.at(0)).pinned,
        BookingRates.decodeRate('36/5'),
      );
      expect(
        tester.widget<BookingRateField>(rates.at(1)).pinned,
        BookingRates.decodeRate('723/100'),
      );

      final transferToAccount = find.byKey(
        const ValueKey('transfer-to-account-tile'),
      );
      await tester.ensureVisible(transferToAccount);
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: transferToAccount, matching: find.text('eur-bank')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('gbp-bank').last);
      await tester.pumpAndSettle();

      expect(outgoing.amountController.text, '108');
      expect(
        find.descendant(of: incoming, matching: find.text('£—')),
        findsOneWidget,
      );
      final changedRates = find.byType(BookingRateField);
      expect(changedRates, findsNWidgets(2));
      expect(
        tester.widget<BookingRateField>(changedRates.at(0)).pinned,
        BookingRates.decodeRate('36/5'),
      );
      expect(
        tester.widget<BookingRateField>(changedRates.at(1)).pinned,
        isNull,
      );

      await _editFlowAmount(tester, incoming, '100');
      await _setBookingRate(tester, changedRates.at(1), '8');
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      final command = service.transferCommands.single;
      expect(command.amount, Money.parse('108', currency: Currency.usd));
      expect(
        command.incomingAmount,
        Money.parse('100', currency: Currency.gbp),
      );
      expect(
        command.bookingRates.rateFor(Currency.usd),
        BookingRates.decodeRate('36/5'),
      );
      expect(
        command.bookingRates.rateFor(Currency.gbp),
        BookingRates.decodeRate('8'),
      );
      expect(command.bookingRates.rates.containsKey(Currency.eur), isFalse);
    },
  );

  testWidgets(
    'prefills cross-currency arrival and swaps accounts with their currencies',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(
        tester,
        service,
        settlementAccounts: [
          _account('usd-cash', currency: Currency.usd),
          _account('cny-bank'),
        ],
        exchangeQuotes: {
          Currency.usd: (
            currency: Currency.usd,
            cnyPerUnit: Decimal.parse('7').toRational(),
            date: DateTime.now(),
            source: DataProvider.safe,
          ),
        },
        formPage: const TransactionFormPage(
          initialMode: TransactionFormInitialMode.transfer,
          initialFromAccountId: 'usd-cash',
          initialToAccountId: 'cny-bank',
        ),
      );

      final mainAmount = find.byType(TransactionAmountInput);
      final incoming = find.byKey(const ValueKey('transfer-incoming-amount'));
      final outgoing = find.byKey(const ValueKey('transfer-outflow'));
      final swap = find.byKey(const ValueKey('swap-transfer-accounts'));
      final divider = find.descendant(
        of: find.byKey(const ValueKey('transfer-account-card')),
        matching: find.byType(AppListDivider),
      );
      expect(tester.getCenter(swap), tester.getCenter(divider));
      final controller = tester
          .widget<TransactionAmountInput>(mainAmount)
          .amountController;
      controller.text = '30';
      await tester.pump();
      expect(
        find.descendant(of: incoming, matching: find.text('¥210.00')),
        findsOneWidget,
      );
      expect(find.byType(BookingRateField), findsNothing);

      await _editFlowAmount(tester, incoming, '203');
      controller.text = '31';
      await tester.pump();
      expect(
        find.descendant(of: incoming, matching: find.text('¥203.00')),
        findsOneWidget,
      );

      await tester.tap(swap);
      await tester.pumpAndSettle();
      expect(controller.text, '203.00');
      expect(
        find.descendant(of: outgoing, matching: find.text('¥203.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: incoming, matching: find.text(r'$31.00')),
        findsOneWidget,
      );
      final toCard = find.byKey(const ValueKey('transfer-to-account-tile'));
      expect(
        find.descendant(of: toCard, matching: find.text('usd-cash')),
        findsOneWidget,
      );
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      final command = service.transferCommands.single;
      expect(command.amount, Money.parse('203', currency: Currency.cny));
      expect(command.incomingAmount, Money.parse('31', currency: Currency.usd));
      expect(
        command.bookingRates.rateFor(Currency.usd),
        BookingRates.decodeRate('203/31'),
      );
    },
  );

  testWidgets(
    'base-currency transfer hides rounded base estimates and books the entered arrival',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(
        tester,
        service,
        settlementAccounts: [
          _account('cash'),
          _account('usd', currency: Currency.usd),
        ],
        exchangeQuotes: {
          Currency.usd: (
            currency: Currency.usd,
            cnyPerUnit: BookingRates.decodeRate('3353/500'),
            date: DateTime.now(),
            source: DataProvider.safe,
          ),
        },
        formPage: const TransactionFormPage(
          initialMode: TransactionFormInitialMode.transfer,
          initialFromAccountId: 'cash',
          initialToAccountId: 'usd',
        ),
      );
      final controller = tester
          .widget<TransactionAmountInput>(find.byType(TransactionAmountInput))
          .amountController;
      controller.text = '100';
      await tester.pump();
      final incoming = find.byKey(const ValueKey('transfer-incoming-amount'));
      expect(
        find.descendant(of: incoming, matching: find.text(r'$14.91')),
        findsOneWidget,
      );
      expect(find.byType(BookingRateField), findsNothing);
      expect(find.text('¥99.99'), findsNothing);

      controller.text = '720';
      await tester.pump();
      await _editFlowAmount(tester, incoming, '102');
      controller.text = '721';
      await tester.pump();
      expect(
        find.descendant(of: incoming, matching: find.text(r'$102.00')),
        findsOneWidget,
      );
      controller.text = '720';
      await tester.pump();
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      final command = service.transferCommands.single;
      expect(
        command.incomingAmount,
        Money.parse('102', currency: Currency.usd),
      );
      expect(
        command.bookingRates.rateFor(Currency.usd),
        BookingRates.decodeRate('120/17'),
      );
      expect(
        command.bookingRates.book(command.incomingAmount!).baseAmount,
        Money.parse('720', currency: Currency.cny),
      );
    },
  );

  testWidgets(
    'foreign transfer prefills arrival from quotes independently of confirmed booking amounts',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(
        tester,
        service,
        settlementAccounts: [
          _account('usd', currency: Currency.usd),
          _account('eur', currency: Currency.eur),
        ],
        exchangeQuotes: {
          for (final (currency, rate) in [
            (Currency.usd, '36/5'),
            (Currency.eur, '8'),
          ])
            currency: (
              currency: currency,
              cnyPerUnit: BookingRates.decodeRate(rate),
              date: DateTime.now(),
              source: DataProvider.safe,
            ),
        },
        formPage: const TransactionFormPage(
          initialMode: TransactionFormInitialMode.transfer,
          initialFromAccountId: 'usd',
          initialToAccountId: 'eur',
        ),
      );
      final controller = tester
          .widget<TransactionAmountInput>(find.byType(TransactionAmountInput))
          .amountController;
      controller.text = '80';
      await tester.pump();
      final incoming = find.byKey(const ValueKey('transfer-incoming-amount'));
      expect(
        find.descendant(of: incoming, matching: find.text('€72.00')),
        findsOneWidget,
      );
      final rates = find.byType(BookingRateField);
      expect(rates, findsNWidgets(2));
      await _setBookingRate(tester, rates.first, '10');
      expect(
        find.descendant(of: incoming, matching: find.text('€72.00')),
        findsOneWidget,
      );
      await _setBookingRate(tester, rates.last, '9');
      expect(
        find.descendant(of: incoming, matching: find.text('€72.00')),
        findsOneWidget,
      );
      await _editFlowAmount(tester, incoming, '75');
      await _setBookingRate(tester, rates.last, '9.2');
      expect(
        find.descendant(of: rates.first, matching: find.text('¥800.00')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: rates.last, matching: find.text('¥690.00')),
        findsOneWidget,
      );
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      final command = service.transferCommands.single;
      expect(command.amount, Money.parse('80', currency: Currency.usd));
      expect(command.incomingAmount, Money.parse('75', currency: Currency.eur));
      expect(
        command.bookingRates.rateFor(Currency.usd),
        BookingRates.decodeRate('10'),
      );
      expect(
        command.bookingRates.rateFor(Currency.eur),
        BookingRates.decodeRate('46/5'),
      );
    },
  );

  testWidgets('same-currency transfer uses one shared booking rate', (
    tester,
  ) async {
    final service = _FakeTransactionPostingAppService();
    await _pumpTransactionForm(
      tester,
      service,
      settlementAccounts: [
        _account('usd-cash', currency: Currency.usd),
        _account('usd-bank', currency: Currency.usd),
      ],
      formPage: const TransactionFormPage(
        initialMode: TransactionFormInitialMode.transfer,
        initialFromAccountId: 'usd-cash',
        initialToAccountId: 'usd-bank',
      ),
    );

    final rateFields = find.byType(BookingRateField);
    expect(rateFields, findsNWidgets(2));
    expect(
      tester
          .widget<InkWell>(
            find.byKey(const ValueKey('transfer-incoming-amount')),
          )
          .onTap,
      isNull,
    );
    final amount = tester.widget<TransactionAmountInput>(
      find.byType(TransactionAmountInput),
    );
    amount.amountController.text = '20';
    await tester.pump();
    await _setBookingRate(tester, rateFields.first, '7.2');
    expect(
      tester.widget<BookingRateField>(rateFields.last).pinned,
      BookingRates.decodeRate('36/5'),
    );
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    final command = service.transferCommands.single;
    expect(command.amount, Money.parse('20', currency: Currency.usd));
    expect(command.incomingAmount, command.amount);
    expect(
      command.bookingRates.rateFor(Currency.usd),
      BookingRates.decodeRate('36/5'),
    );
    expect(command.bookingRates.rates.keys.toSet(), {
      Currency.cny,
      Currency.usd,
    });
  });

  testWidgets('editing a cross-currency transfer restores historical rates', (
    tester,
  ) async {
    final rates = BookingRates(Currency.cny, {
      Currency.usd: BookingRates.decodeRate('361/54'),
      Currency.eur: BookingRates.decodeRate('723/100'),
    });
    final usd = Money.parse('108', currency: Currency.usd);
    final eur = Money.parse('100', currency: Currency.eur);
    final accounts = {
      'usd-cash': _account('usd-cash', currency: Currency.usd),
      'eur-bank': _account('eur-bank', currency: Currency.eur),
    };
    final detail = TransactionReadModel.fromTransaction(
      transaction: Transaction(
        id: 'tx-1',
        businessPurpose: BusinessPurpose.transfer,
        occurredAt: DateTime(2026, 10, 17),
        primaryAmount: usd,
        baseAmount: Money.parse('722', currency: Currency.cny),
        bookingRates: rates,
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
        sourceKind: SourceKind.manual,
      ),
      createdAt: DateTime(2026, 10, 17),
      lines: [
        TransactionLine(
          id: 'out',
          transactionId: 'tx-1',
          lineNo: 1,
          role: TransactionRole.settlementOut,
          accountId: 'usd-cash',
          amount: usd,
          baseAmount: Money.parse('722', currency: Currency.cny),
        ),
        TransactionLine(
          id: 'in',
          transactionId: 'tx-1',
          lineNo: 2,
          role: TransactionRole.settlementIn,
          accountId: 'eur-bank',
          amount: eur,
          baseAmount: Money.parse('723', currency: Currency.cny),
        ),
      ],
    );
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      settlementAccounts: accounts.values.toList(),
      formPage: const TransactionFormPage(editTransactionId: 'tx-1'),
      editDetail: detail,
      accountsById: accounts,
    );

    expect(
      tester
          .widget<TransactionAmountInput>(find.byType(TransactionAmountInput))
          .amountController
          .text,
      '108',
    );
    expect(find.text('€100.00'), findsOneWidget);
    final rateFields = tester.widgetList<BookingRateField>(
      find.byType(BookingRateField),
    );
    expect(rateFields.map((field) => field.original.currency), [
      Currency.usd,
      Currency.eur,
    ]);
    expect(rateFields.map((field) => field.pinned), [
      BookingRates.decodeRate('361/54'),
      BookingRates.decodeRate('723/100'),
    ]);
    expect(rateFields.every((field) => field.historical), isTrue);
  });

  testWidgets('selects expense scenes and filters advance account profiles', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      advanceReceivableAccounts: [
        _account('报销A', profileKey: AccountProfileKind.reimbursement.key),
        _account('应收B', profileKey: AccountProfileKind.receivable.key),
      ],
    );

    expect(find.text('再记'), findsNothing);
    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();

    expect(find.text('选择场景'), findsNothing);
    expect(find.text('普通支出'), findsOneWidget);
    expect(find.text('报销'), findsOneWidget);
    expect(find.text('代付'), findsOneWidget);
    expect(find.text('AA'), findsOneWidget);
    expect(find.text('报销（账户）'), findsOneWidget);
    expect(find.text('AA（账户）'), findsOneWidget);

    await tester.tap(find.text('报销'));
    await tester.pumpAndSettle();
    expect(find.text('不报销'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('advance-account-option')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('account-picker-layout-toggle')),
      findsOneWidget,
    );
    expect(find.text('选择报销账户'), findsNothing);
    expect(find.text('报销A'), findsOneWidget);
    expect(find.text('应收B'), findsNothing);

    Navigator.of(
      tester.element(
        find.byKey(const ValueKey('account-picker-layout-toggle')),
      ),
    ).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('代付'));
    await tester.pumpAndSettle();
    expect(find.text('不代付'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('advance-account-option')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('account-picker-layout-toggle')),
      findsOneWidget,
    );
    expect(find.text('选择垫付账户'), findsNothing);
    expect(find.text('报销A'), findsOneWidget);
    expect(find.text('应收B'), findsOneWidget);
  });

  testWidgets('shows all grouped scene grids from every transaction tab', (
    tester,
  ) async {
    await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

    const expectedItems = {
      'expense': ['普通支出', '消费分期', '摊销', 'AA', '报销', '代付', 'AA（账户）', '报销（账户）'],
      'income': ['普通收入', '摊销'],
      'transfer': ['转账'],
      'relations': ['借入', '借出', '押金'],
    };

    for (final tab in ['支出', '收入', '转账', '往来']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();

      expect(find.text('选择场景'), findsNothing);
      for (final entry in expectedItems.entries) {
        final group = find.byKey(
          ValueKey('app-choice-grid-group-${entry.key}'),
        );
        final grid = find.byKey(ValueKey('app-choice-grid-${entry.key}'));
        expect(group, findsOneWidget);
        expect(grid, findsOneWidget);
        for (final label in entry.value) {
          expect(
            find.descendant(of: grid, matching: find.text(label)),
            findsOneWidget,
          );
        }
      }

      final groupTops = [
        for (final id in expectedItems.keys)
          tester
              .getTopLeft(find.byKey(ValueKey('app-choice-grid-group-$id')))
              .dy,
      ];
      expect(
        groupTops,
        orderedEquals([...groupTops]..sort()),
        reason: '支出、收入、转账、往来应按顺序纵向排列',
      );

      Navigator.of(
        tester.element(find.byKey(const ValueKey('app-choice-grid-expense'))),
      ).pop();
      await tester.pumpAndSettle();
    }
  });

  testWidgets(
    'keeps consumption installment in the expense form with credit accounts only',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        settlementAccounts: [
          _account('cash'),
          _account('credit', profileKey: AccountProfileKind.credit.key),
          _account('loan', profileKey: AccountProfileKind.loan.key),
        ],
      );

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final scene = _sceneItem('expense', '消费分期');
      await tester.ensureVisible(scene);
      await tester.tap(scene);
      await tester.pumpAndSettle();

      expect(find.byType(TransactionFormPage), findsOneWidget);
      final account = find.byKey(
        const ValueKey('consumption-installment-account-option'),
      );
      expect(account, findsOneWidget);
      expect(
        find.byKey(const ValueKey('consumption-installment-configuration')),
        findsOneWidget,
      );

      await tester.tap(account);
      await tester.pumpAndSettle();
      expect(find.text('credit'), findsWidgets);
      expect(find.text('cash'), findsNothing);
      expect(find.text('loan'), findsNothing);
    },
  );

  testWidgets(
    'uses ordinary split accounts and keeps installment controls visible',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        settlementAccounts: [
          _account('credit', profileKey: AccountProfileKind.credit.key),
        ],
        fundAccounts: [_account('cash')],
      );

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final scene = _sceneItem('expense', '消费分期');
      await tester.ensureVisible(scene);
      await tester.tap(scene);
      await tester.pumpAndSettle();
      await tester.tap(find.text('分项'));
      await tester.pumpAndSettle();

      expect(find.text('组合支付'), findsOneWidget);
      final configuration = find.byKey(
        const ValueKey('consumption-installment-configuration'),
      );
      final installmentAccount = find.byKey(
        const ValueKey('consumption-installment-account-option'),
      );
      final excludeStats = find.text('不计收支');
      expect(installmentAccount, findsOneWidget);
      expect(configuration, findsOneWidget);
      expect(excludeStats, findsOneWidget);
      expect(
        tester.getTopLeft(installmentAccount).dx,
        lessThan(tester.getTopLeft(configuration).dx),
      );
      expect(
        tester.getTopLeft(configuration).dx,
        lessThan(tester.getTopLeft(excludeStats).dx),
      );

      final settlements = tester.widget<TransactionInlineAllocationColumn>(
        find.byKey(const ValueKey('expense-settlement-allocations')),
      );
      expect(settlements.options.map((option) => option.accountId), [
        'credit',
        'cash',
      ]);
    },
  );

  testWidgets(
    'adds expense and income amortization with account and configuration controls',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        settlementAccounts: [
          _account('cash'),
          _account('credit', profileKey: AccountProfileKind.credit.key),
          _account('payable', profileKey: AccountProfileKind.payable.key),
        ],
        fundAccounts: [_account('cash')],
        prepaidExpenseAccounts: [
          _account(
            'prepaid',
            profileKey: AccountProfileKind.prepaidExpense.key,
          ),
        ],
        deferredIncomeAccounts: [
          _account(
            'deferred',
            profileKey: AccountProfileKind.deferredIncome.key,
          ),
        ],
        incomeTree: [
          CategoryNode(account: _category('salary', type: AccountType.income)),
        ],
      );

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final expenseAmortization = _sceneItem('expense', '摊销');
      await tester.ensureVisible(expenseAmortization);
      await tester.tap(expenseAmortization);
      await tester.pumpAndSettle();

      final primaryAccount = find.byKey(
        const ValueKey('expense-primary-account-option'),
      );
      final deferralAccount = find.byKey(
        const ValueKey('amortization-deferral-account-option'),
      );
      final configuration = find.byKey(
        const ValueKey('amortization-configuration'),
      );
      expect(primaryAccount, findsOneWidget);
      expect(deferralAccount, findsOneWidget);
      expect(configuration, findsOneWidget);
      expect(find.text('prepaid'), findsOneWidget);
      expect(
        tester.getTopLeft(primaryAccount).dx,
        lessThan(tester.getTopLeft(deferralAccount).dx),
      );
      expect(
        tester.getTopLeft(deferralAccount).dx,
        lessThan(tester.getTopLeft(configuration).dx),
      );
      expect(
        tester.getTopLeft(configuration).dx,
        lessThan(tester.getTopLeft(find.text('不计收支')).dx),
      );

      await tester.tap(primaryAccount);
      await tester.pumpAndSettle();
      expect(find.text('cash'), findsWidgets);
      expect(find.text('credit'), findsWidgets);
      expect(find.text('payable'), findsWidgets);
      Navigator.of(
        tester.element(
          find.byKey(const ValueKey('account-picker-layout-toggle')),
        ),
      ).pop();
      await tester.pumpAndSettle();

      await tester.tap(configuration);
      await tester.pumpAndSettle();
      expect(find.text('摊销配置'), findsOneWidget);
      expect(find.text('首期日期'), findsOneWidget);
      expect(find.text('使用此配置'), findsOneWidget);
      await tester.tap(find.text('使用此配置'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('amortization-configuration')),
        findsOneWidget,
      );

      await tester.tap(find.text('收入'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final incomeAmortization = _sceneItem('income', '摊销');
      await tester.ensureVisible(incomeAmortization);
      await tester.tap(incomeAmortization);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('amortization-deferral-account-option')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('amortization-configuration')),
        findsOneWidget,
      );
      expect(find.text('deferred'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('toggle-transaction-entry-mode')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('toggle-transaction-entry-mode')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('income-category-allocations')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('income-settlement-allocations')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'uses normal settlement accounts for split amortization payments',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        settlementAccounts: [
          _account('cash'),
          _account('credit', profileKey: AccountProfileKind.credit.key),
          _account('payable', profileKey: AccountProfileKind.payable.key),
        ],
        fundAccounts: [_account('cash')],
        ordinaryReceivableAccounts: [
          _account('receivable', profileKey: AccountProfileKind.receivable.key),
        ],
        prepaidExpenseAccounts: [
          _account(
            'prepaid',
            profileKey: AccountProfileKind.prepaidExpense.key,
          ),
        ],
      );

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final expenseAmortization = _sceneItem('expense', '摊销');
      await tester.ensureVisible(expenseAmortization);
      await tester.tap(expenseAmortization);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('toggle-transaction-entry-mode')),
      );
      await tester.pumpAndSettle();

      final settlements = tester.widget<TransactionInlineAllocationColumn>(
        find.byKey(const ValueKey('expense-settlement-allocations')),
      );
      expect(settlements.options.map((option) => option.accountId), [
        'cash',
        'credit',
        'payable',
      ]);
    },
  );

  testWidgets(
    'creates amortization with the default configuration without opening it',
    (tester) async {
      final amortizationService = _FakeAmortizationPlanAppService();
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        amortizationService: amortizationService,
        settlementAccounts: [_account('cash')],
        fundAccounts: [_account('cash')],
        prepaidExpenseAccounts: [
          _account(
            'prepaid',
            profileKey: AccountProfileKind.prepaidExpense.key,
          ),
        ],
      );

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final expenseAmortization = _sceneItem('expense', '摊销');
      await tester.ensureVisible(expenseAmortization);
      await tester.tap(expenseAmortization);
      await tester.pumpAndSettle();
      await tester.tap(find.text('food'));
      await tester.pump();
      await tester.tap(find.text('1'));
      await tester.pump();
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();

      expect(amortizationService.commands, hasLength(1));
      final command = amortizationService.commands.single;
      expect(command.cadenceUnit, AmortizationCadenceUnit.monthly);
      expect(command.cadenceInterval, 1);
      expect(command.recognitionCount, 1);
      expect(command.firstRecognitionAt.isAfter(command.occurredAt), isTrue);
    },
  );

  testWidgets('opens a routed new amortization directly in its scene', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      fundAccounts: [_account('cash')],
      deferredIncomeAccounts: [
        _account('deferred', profileKey: AccountProfileKind.deferredIncome.key),
      ],
      formPage: const TransactionFormPage(
        initialMode: TransactionFormInitialMode.income,
        initialAmortizationKind: AmortizationKind.deferredIncome,
        initialAmortizationDeferralAccountId: 'deferred',
      ),
    );

    expect(
      find.byKey(const ValueKey('amortization-deferral-account-option')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('amortization-configuration')),
      findsOneWidget,
    );
    expect(find.text('deferred'), findsOneWidget);
  });

  testWidgets('opens the shared loan configuration page for consumption', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      settlementAccounts: [
        _account('credit', profileKey: AccountProfileKind.credit.key),
      ],
    );

    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();
    final scene = _sceneItem('expense', '消费分期');
    await tester.ensureVisible(scene);
    await tester.tap(scene);
    await tester.pumpAndSettle();
    await tester.tap(find.text('1'));
    await tester.pump();
    await tester.tap(
      find.byKey(const ValueKey('consumption-installment-configuration')),
    );
    await tester.pumpAndSettle();

    expect(find.text('贷款配置'), findsOneWidget);
    expect(find.text('贷款'), findsOneWidget);
    expect(find.text('使用此配置'), findsOneWidget);

    final principalRow = find.ancestor(
      of: find.text('本金'),
      matching: find.byType(AppPlainTextFormRow),
    );
    expect(principalRow, findsOneWidget);
    await tester.enterText(
      find.descendant(of: principalRow, matching: find.byType(TextField)),
      '20.00',
    );
    expect(
      tester
          .widget<TextField>(
            find.descendant(of: principalRow, matching: find.byType(TextField)),
          )
          .controller
          ?.text,
      '20.00',
    );
  });

  testWidgets(
    'switches modes and expense scenes from the grouped scene grids',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        settlementAccounts: const [],
      );

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final incomeScene = _sceneItem('income', '普通收入');
      await tester.ensureVisible(incomeScene);
      await tester.tap(incomeScene);
      await tester.pumpAndSettle();
      expect(find.text('收入账户为空'), findsOneWidget);

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final borrowingScene = _sceneItem('relations', '借入');
      await tester.ensureVisible(borrowingScene);
      await tester.tap(borrowingScene);
      await tester.pumpAndSettle();
      expect(find.text('负债账户'), findsOneWidget);

      await tester.tap(find.text('场景'));
      await tester.pumpAndSettle();
      final aaScene = _sceneItem('expense', 'AA');
      await tester.ensureVisible(aaScene);
      await tester.tap(aaScene);
      await tester.pumpAndSettle();
      expect(find.text('不AA'), findsOneWidget);
    },
  );

  testWidgets('sets AA headcount from the advance account row', (tester) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      advanceReceivableAccounts: [
        _account('应收A', profileKey: AccountProfileKind.receivable.key),
      ],
    );

    await tester.tap(find.text('场景'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('AA'));
    await tester.pumpAndSettle();

    expect(find.text('不AA'), findsOneWidget);
    expect(find.text('2人'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('advance-account-option')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('应收A'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('0'));
    await tester.pumpAndSettle();
    expect(find.text('按 2 人 AA：自承担 150.00，垫付 150.00'), findsOneWidget);
    expect(find.text('垫付金额'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('aa-people-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('aa-people-plus')));
    await tester.tap(find.byKey(const ValueKey('aa-people-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('3人'), findsOneWidget);
    expect(find.text('按 3 人 AA：自承担 100.00，垫付 200.00'), findsOneWidget);
  });

  testWidgets('switches category and account panes to inline allocation mode', (
    tester,
  ) async {
    await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

    await tester.tap(find.text('分项'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('expense-entry-allocated')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('expense-category-allocations')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('expense-settlement-allocations')),
      findsOneWidget,
    );
    expect(find.text('添加分类'), findsOneWidget);
    expect(find.text('添加账户'), findsOneWidget);
    expect(find.text('多分类'), findsOneWidget);
    expect(find.text('组合支付'), findsOneWidget);
    expect(find.text('分项'), findsOneWidget);
    expect(find.text('普通'), findsNothing);
    expect(
      find.byKey(const ValueKey('expense-primary-account-option')),
      findsNothing,
    );
    final categoryPane = tester.getRect(
      find.byKey(const ValueKey('expense-category-allocations')),
    );
    final accountPane = tester.getRect(
      find.byKey(const ValueKey('expense-settlement-allocations')),
    );
    expect(accountPane.top, greaterThan(categoryPane.bottom));
    expect(find.text('7'), findsOneWidget);
    expect(
      find.ancestor(of: find.text('普通'), matching: find.byType(TextButton)),
      findsNothing,
    );
  });

  testWidgets('switches a USD expense to inline allocation mode', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      settlementAccounts: [_account('usd-cash', currency: Currency.usd)],
      formPage: const TransactionFormPage(initialFromAccountId: 'usd-cash'),
    );

    final amount = tester.widget<TransactionAmountInput>(
      find.byType(TransactionAmountInput),
    );
    amount.amountController.text = '30';
    await tester.pump();
    await tester.tap(find.text('分项'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.byKey(const ValueKey('expense-category-allocations')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TransactionInlineAllocationColumn>(
            find.byKey(const ValueKey('expense-category-allocations')),
          )
          .allocations,
      isEmpty,
    );
    expect(
      tester
          .widget<TransactionInlineAllocationColumn>(
            find.byKey(const ValueKey('expense-settlement-allocations')),
          )
          .allocations
          .single
          .amount
          .currency,
      Currency.usd,
    );

    await tester.tap(find.text('添加分类'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('food'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, '确定'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      tester
          .widget<TransactionInlineAllocationColumn>(
            find.byKey(const ValueKey('expense-category-allocations')),
          )
          .allocations
          .single
          .amount
          .currency,
      Currency.usd,
    );
  });

  testWidgets('supports income category and account allocations', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      settlementAccounts: [_account('bank'), _account('cash')],
      incomeTree: [
        CategoryNode(account: _category('salary', type: AccountType.income)),
        CategoryNode(account: _category('bonus', type: AccountType.income)),
      ],
    );

    await tester.tap(find.text('收入'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('salary'));
    await tester.tap(find.text('分项'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('income-entry-allocated')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('income-category-allocations')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('income-settlement-allocations')),
      findsOneWidget,
    );
    expect(find.text('添加分类'), findsOneWidget);
    expect(find.text('添加收款账户'), findsOneWidget);
    expect(find.text('组合收款'), findsOneWidget);
  });

  testWidgets('shows allocation totals in each card header', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      textScaler: const TextScaler.linear(1.3),
    );

    await tester.tap(find.text('food'));
    await tester.tap(find.text('7'));
    await tester.tap(find.text('分项'));
    await tester.pumpAndSettle();

    final categoryCard = find.byKey(
      const ValueKey('expense-category-allocations'),
    );
    final settlementCard = find.byKey(
      const ValueKey('expense-settlement-allocations'),
    );

    _expectAllocationHeaderOrder(
      tester,
      card: categoryCard,
      title: '多分类',
      itemCount: '1项',
      status: '合计 7',
    );
    _expectAllocationHeaderOrder(
      tester,
      card: settlementCard,
      title: '组合支付',
      itemCount: '1项',
      status: '已匹配',
    );
  });

  testWidgets(
    'edits allocation amounts inline and switches each row directly',
    (tester) async {
      await _pumpTransactionForm(
        tester,
        _FakeTransactionPostingAppService(),
        settlementAccounts: [_account('cash'), _account('card')],
        expenseTree: [
          CategoryNode(account: _category('food')),
          CategoryNode(account: _category('drink')),
        ],
      );

      await tester.tap(find.text('food'));
      await tester.tap(find.text('7'));
      await tester.tap(find.text('分项'));
      await tester.pumpAndSettle();

      final categoryAmount = find.descendant(
        of: find.byKey(const ValueKey('allocation-amount-food')),
        matching: find.byType(TextFormField),
      );
      await tester.enterText(categoryAmount, '70');
      await tester.pump();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(find.byKey(const ValueKey('allocation-option-food')));
      await tester.pumpAndSettle();
      expect(find.byType(CategoryGridPicker), findsOneWidget);
      await tester.tap(find.text('drink'));
      await tester.tap(find.widgetWithText(FilledButton, '确定'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('allocation-option-drink')),
        findsOneWidget,
      );
      final switchedCategoryAmount = tester.widget<TextFormField>(
        find.descendant(
          of: find.byKey(const ValueKey('allocation-amount-drink')),
          matching: find.byType(TextFormField),
        ),
      );
      expect(switchedCategoryAmount.controller?.text, '70');
      expect(find.byType(AlertDialog), findsNothing);

      tester.testTextInput.hide();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      final accountLabel = find.text('cash');
      await tester.dragUntilVisible(
        accountLabel,
        find.byType(ListView).first,
        const Offset(0, -100),
      );
      await tester.drag(find.byType(ListView).first, const Offset(0, -80));
      await tester.pumpAndSettle();
      await tester.tap(accountLabel);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('account-picker-layout-toggle')),
        findsOneWidget,
      );
      expect(find.text('选择账户'), findsNothing);
      await tester.tap(find.text('card'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('allocation-option-card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('expense-primary-account-option')),
        findsNothing,
      );
      expect(find.byType(AlertDialog), findsNothing);
    },
  );

  testWidgets('adds category and account rows before entering amounts', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      settlementAccounts: [_account('cash'), _account('card')],
      expenseTree: [CategoryNode(account: _category('food'))],
    );

    await tester.tap(find.text('分项'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('添加分类'));
    await tester.pumpAndSettle();

    expect(find.byType(CategoryGridPicker), findsOneWidget);
    await tester.tap(find.text('food'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, '确定'));
    await tester.pumpAndSettle();

    final categoryAmount = find.descendant(
      of: find.byKey(const ValueKey('allocation-amount-food')),
      matching: find.byType(TextFormField),
    );
    expect(tester.widget<TextFormField>(categoryAmount).controller?.text, '');
    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(categoryAmount, '60');
    await tester.pump();

    tester.testTextInput.hide();
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final addAccount = find.text('添加账户');
    await tester.dragUntilVisible(
      addAccount,
      find.byType(ListView).first,
      const Offset(0, -100),
    );
    await tester.drag(find.byType(ListView).first, const Offset(0, -80));
    await tester.pumpAndSettle();
    await tester.tap(addAccount);
    await tester.pumpAndSettle();
    await tester.tap(find.text('card'));
    await tester.pumpAndSettle();

    final accountAmount = find.descendant(
      of: find.byKey(const ValueKey('allocation-amount-card')),
      matching: find.byType(TextFormField),
    );
    expect(tester.widget<TextFormField>(accountAmount).controller?.text, '');
    expect(find.byType(AlertDialog), findsNothing);
    await tester.enterText(accountAmount, '40');
    await tester.pump();
    expect(tester.widget<TextFormField>(accountAmount).controller?.text, '40');
  });

  testWidgets('keeps category full width and expense account on option row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

    expect(
      tester.getSize(find.byType(CategoryGridPicker)).width,
      greaterThan(300),
    );
    final dateText = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          RegExp(
            r'^(今天|\d{1,2}/\d{1,2}) \d{2}:\d{2}$',
          ).hasMatch(widget.data ?? ''),
    );
    expect(dateText, findsOneWidget);
    expect(find.text('cash'), findsOneWidget);
    expect(
      (tester.getCenter(find.text('cash')).dy - tester.getCenter(dateText).dy)
          .abs(),
      lessThan(8),
    );
  });

  testWidgets(
    'places transfer adjustments in the horizontally scrolling options and updates outflow',
    (tester) async {
      // Pin this geometry assertion to the target phone viewport instead of the
      // default 800x600 test view.
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

      expect(find.byKey(const ValueKey('transfer-fee-input')), findsNothing);

      await tester.tap(find.text('转账'));
      await tester.pumpAndSettle();

      final accountCard = find.byKey(const ValueKey('transfer-account-card'));
      final toAccountTile = find.byKey(
        const ValueKey('transfer-to-account-tile'),
      );
      final feeInput = find.byKey(const ValueKey('transfer-fee-input'));
      final discountInput = find.byKey(
        const ValueKey('transfer-discount-input'),
      );
      expect(accountCard, findsOneWidget);
      expect(toAccountTile, findsOneWidget);
      expect(feeInput, findsOneWidget);
      expect(discountInput, findsOneWidget);
      expect(find.text('转出账户'), findsOneWidget);
      expect(find.text('转入账户'), findsOneWidget);
      final book = find.byKey(const ValueKey('transaction-book-option'));
      expect(tester.getTopLeft(feeInput).dy, tester.getTopLeft(book).dy);
      expect(
        tester.getRect(feeInput).top,
        greaterThanOrEqualTo(tester.getRect(toAccountTile).bottom),
      );
      expect(
        tester.getRect(discountInput).left,
        greaterThanOrEqualTo(tester.getRect(feeInput).right),
      );

      tester
              .widget<TextFormField>(
                find.byKey(const ValueKey('transaction-amount-input')),
              )
              .controller!
              .text =
          '100';
      await tester.pump();
      await _editFlowAmount(tester, feeInput, '5');
      await _editFlowAmount(tester, discountInput, '2');
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('transfer-outflow')),
          matching: find.text('¥103.00'),
        ),
        findsOneWidget,
      );
      final optionScroll = find.ancestor(
        of: book,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
      );
      final budget = find.text('不计预算');
      final keypad = find.text('完成');
      final keypadTop = tester.getTopLeft(keypad).dy;
      await tester.drag(optionScroll, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(budget.hitTestable(), findsOneWidget);
      expect(tester.getTopLeft(keypad).dy, keypadTop);
      expect(find.text('转账'), findsOneWidget);
    },
  );

  testWidgets('places the tag and allocation action above amount options', (
    tester,
  ) async {
    await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

    final dateText = find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          RegExp(
            r'^(今天|\d{1,2}/\d{1,2}) \d{2}:\d{2}$',
          ).hasMatch(widget.data ?? ''),
    );
    expect(dateText, findsOneWidget);
    expect(find.text('标签'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('标签')).dy,
      lessThan(tester.getTopLeft(dateText).dy),
    );
    expect(
      tester.getTopLeft(find.text('标签')).dy,
      lessThan(tester.getTopLeft(find.byType(TransactionAmountInput)).dy),
    );
    final actionRow = tester.getRect(
      find.byKey(const ValueKey('transaction-metadata-action-row')),
    );
    final entryMode = tester.getRect(
      find.byKey(const ValueKey('toggle-transaction-entry-mode')),
    );
    expect(actionRow.right - entryMode.right, lessThan(4));
  });

  testWidgets('keeps the tag row above amount for every transaction mode', (
    tester,
  ) async {
    await _pumpTransactionForm(tester, _FakeTransactionPostingAppService());

    for (final mode in const ['支出', '收入', '转账', '往来']) {
      await tester.tap(find.text(mode));
      await tester.pumpAndSettle();
      expect(find.text('标签'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('标签')).dy,
        lessThan(tester.getTopLeft(find.byType(TransactionAmountInput)).dy),
      );
    }
  });

  testWidgets('selects a counterparty to the left of tags', (tester) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      counterparties: const [CounterpartyView(id: 'cp-ziroom', name: '自如')],
    );

    expect(find.text('对手方'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('对手方')).dx,
      lessThan(tester.getTopLeft(find.text('标签')).dx),
    );

    await tester.tap(
      find.byKey(const ValueKey('transaction-counterparty-action')),
    );
    await tester.pumpAndSettle();
    expect(find.text('选择对手方'), findsOneWidget);
    await tester.tap(find.text('自如'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppLabel, '自如'), findsOneWidget);
    expect(find.text('对手方'), findsNothing);
  });

  testWidgets('creates and submits a new counterparty', (tester) async {
    final fakeService = _FakeTransactionPostingAppService();
    await _pumpTransactionForm(tester, fakeService);

    await tester.tap(
      find.byKey(const ValueKey('transaction-counterparty-action')),
    );
    await tester.pumpAndSettle();
    final searchField = find.descendant(
      of: find.byKey(const ValueKey('counterparty-search-field')),
      matching: find.byType(TextField),
    );
    await tester.enterText(searchField, '贝壳');
    await tester.pump();
    await tester.tap(find.text('创建对手方“贝壳”'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppLabel, '贝壳'), findsOneWidget);
    await tester.tap(find.text('food'));
    await tester.tap(find.text('1'));
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();

    expect(fakeService.commands.single.counterpartyId, isNotNull);
  });

  testWidgets(
    'shows and submits a newly created tag before the tag stream refreshes',
    (tester) async {
      final service = _FakeTransactionPostingAppService();
      await _pumpTransactionForm(tester, service);
      await tester.tap(find.text('标签'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, '装修');
      await tester.pump();
      await tester.tap(find.text('创建标签“装修”'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, '确定'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppLabel, '装修'), findsOneWidget);
      await tester.tap(find.text('food'));
      await tester.tap(find.text('1'));
      await tester.tap(find.text('完成'));
      await tester.pumpAndSettle();
      expect(service.commands.single.tagIds, {'tag-1'});
    },
  );

  testWidgets('renders selected tags as badges that can be edited', (
    tester,
  ) async {
    await _pumpTransactionForm(
      tester,
      _FakeTransactionPostingAppService(),
      tags: const [
        TagView(id: 'tag-1', name: '工作', sortOrder: 0, usageCount: 1),
        TagView(id: 'tag-2', name: '旅行', sortOrder: 1, usageCount: 0),
      ],
    );

    await tester.tap(find.text('标签'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('工作'));
    await tester.tap(find.text('旅行'));
    await tester.tap(find.widgetWithText(FilledButton, '确定'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppLabel, '工作'), findsOneWidget);
    expect(find.widgetWithText(AppLabel, '旅行'), findsOneWidget);
    expect(find.text('工作、旅行'), findsNothing);

    await tester.tap(find.text('工作'));
    await tester.pumpAndSettle();
    expect(find.text('选择标签'), findsOneWidget);
  });

  testWidgets('new form renders while option queries are loading', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        testLedgerConfigurationOverride(),
        bookSelectionTestOverride,
        bookListTestOverride,
        transactionAccountOptionsProvider.overrideWithValue(
          const AsyncLoading(),
        ),
        categoryTreeProvider(
          AccountType.expense,
        ).overrideWithValue(const AsyncLoading<List<CategoryNode>>()),
        categoryTreeProvider(
          AccountType.income,
        ).overrideWithValue(const AsyncLoading<List<CategoryNode>>()),
        tagListProvider.overrideWithValue(const AsyncLoading<List<TagView>>()),
        counterpartyListProvider.overrideWithValue(
          const AsyncLoading<List<CounterpartyView>>(),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: TransactionFormPage()),
      ),
    );

    expect(find.byType(TransactionAmountInput), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'shows edit loading, initializes controllers, and preserves edited text',
    (tester) async {
      final details = StreamController<TransactionReadModel?>();
      addTearDown(details.close);
      final accounts = {'cash': _account('cash'), 'food': _category('food')};
      final container = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          ..._editQueryOverrides(accounts),
          transactionDetailProvider(
            'tx-1',
          ).overrideWith((ref) => details.stream),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: TransactionFormPage(editTransactionId: 'tx-1'),
          ),
        ),
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.widgetWithText(AppPageHeader, '编辑交易'), findsOneWidget);

      details.add(_transactionDetail('tx-1', note: '原始备注'));
      await tester.pumpAndSettle();

      var input = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      expect(input.amountController.text, '12.34');
      expect(input.noteController.text, '原始备注');

      input.amountController.text = '99.99';
      input.noteController.text = '用户正在编辑';
      container
          .read(
            transactionFormViewModelProvider(
              editTransactionId: 'tx-1',
            ).notifier,
          )
          .setExcludeStats(true);
      await tester.pump();

      input = tester.widget<TransactionAmountInput>(
        find.byType(TransactionAmountInput),
      );
      expect(input.amountController.text, '99.99');
      expect(input.noteController.text, '用户正在编辑');
      await tester.drag(find.byType(ListView).first, const Offset(-200, 0));
      await tester.pumpAndSettle();
      expect(
        container
            .read(transactionFormViewModelProvider(editTransactionId: 'tx-1'))
            .requireValue!
            .mode,
        TransactionFormMode.expense,
      );
      expect(find.text('编辑支出'), findsOneWidget);
      expect(input.amountController.text, '99.99');
    },
  );

  testWidgets('edit submit returns to the caller with the transaction id', (
    tester,
  ) async {
    final accounts = {'cash': _account('cash'), 'food': _category('food')};
    final orchestration = _FakeExpenseSceneOrchestrationAppService(
      _FakeTransactionPostingAppService(),
    );
    String? returnedId;
    final router = GoRouter(
      initialLocation: '/caller',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('首页')),
        ),
        GoRoute(
          path: '/caller',
          builder: (context, state) => Scaffold(
            body: TextButton(
              key: const ValueKey('open-edit-form'),
              onPressed: () async {
                returnedId = await context.push<String>(
                  '/transaction/tx-1/edit',
                );
              },
              child: const Text('调用页'),
            ),
          ),
        ),
        GoRoute(
          path: '/transaction/:id/edit',
          builder: (context, state) =>
              const TransactionFormPage(editTransactionId: 'tx-1'),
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
          testAppDatabaseOverride(),
          ..._editQueryOverrides(accounts),
          transactionDetailProvider(
            'tx-1',
          ).overrideWithValue(AsyncData(_transactionDetail('tx-1'))),
          transactionPostingAppServiceProvider.overrideWithValue(
            _FakeTransactionPostingAppService(),
          ),
          advanceOrchestrationAppServiceProvider.overrideWithValue(
            orchestration,
          ),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('open-edit-form')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('完成'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(orchestration.editCommands, hasLength(1));
    expect(returnedId, 'tx-1');
    expect(find.text('调用页'), findsOneWidget);
    expect(router.routeInformationProvider.value.uri.toString(), '/caller');
  });

  testWidgets('does not reuse controllers between transaction ids', (
    tester,
  ) async {
    final accounts = {'cash': _account('cash'), 'food': _category('food')};
    final container = ProviderContainer(
      overrides: [
        testLedgerConfigurationOverride(),
        bookSelectionTestOverride,
        bookListTestOverride,
        ..._editQueryOverrides(accounts),
        transactionDetailProvider('tx-a').overrideWithValue(
          AsyncData(_transactionDetail('tx-a', note: '交易 A')),
        ),
        transactionDetailProvider('tx-b').overrideWithValue(
          AsyncData(
            _transactionDetail(
              'tx-b',
              amount: const Money(minorUnits: 5678, currency: Currency.cny),
              note: '交易 B',
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    var activeId = 'tx-a';
    late StateSetter setPage;

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              setPage = setState;
              return TransactionFormPage(editTransactionId: activeId);
            },
          ),
        ),
      ),
    );
    await tester.pump();
    var input = tester.widget<TransactionAmountInput>(
      find.byType(TransactionAmountInput),
    );
    input.amountController.text = '88.88';
    input.noteController.text = '交易 A 的临时修改';

    setPage(() => activeId = 'tx-b');
    await tester.pump();

    input = tester.widget<TransactionAmountInput>(
      find.byType(TransactionAmountInput),
    );
    expect(input.amountController.text, '56.78');
    expect(input.noteController.text, '交易 B');
  });
}

List<dynamic> _editQueryOverrides(Map<String, Account> accounts) {
  final accountOptions = TransactionAccountOptions.fromAccounts(
    accounts.values.where(
      (account) =>
          account.type == AccountType.asset ||
          account.type == AccountType.liability,
    ),
  );
  return [
    transactionAccountOptionsProvider.overrideWithValue(
      AsyncData(accountOptions),
    ),
    categoryTreeProvider(
      AccountType.expense,
    ).overrideWithValue(AsyncData([CategoryNode(account: accounts['food']!)])),
    categoryTreeProvider(
      AccountType.income,
    ).overrideWithValue(const AsyncData(<CategoryNode>[])),
    accountsByIdProvider.overrideWithValue(AsyncData(accounts)),
    tagListProvider.overrideWithValue(const AsyncData(<TagView>[])),
    counterpartyListProvider.overrideWithValue(
      const AsyncData(<CounterpartyView>[]),
    ),
    transactionTagIdsProvider(
      'tx-1',
    ).overrideWithValue(const AsyncData(<String>{})),
    transactionTagIdsProvider(
      'tx-a',
    ).overrideWithValue(const AsyncData(<String>{})),
    transactionTagIdsProvider(
      'tx-b',
    ).overrideWithValue(const AsyncData(<String>{})),
  ];
}

Future<void> _pumpTransactionForm(
  WidgetTester tester,
  _FakeTransactionPostingAppService fakeService, {
  ThemeMode themeMode = ThemeMode.light,
  TextScaler textScaler = TextScaler.noScaling,
  List<TagView> tags = const [],
  List<CounterpartyView> counterparties = const [],
  BookSelectionViewModel Function()? bookSelection,
  List<Account>? settlementAccounts,
  Map<Currency, ExchangeQuote> exchangeQuotes = const {},
  List<Account> fundAccounts = const [],
  List<Account> advanceReceivableAccounts = const [],
  List<Account> ordinaryReceivableAccounts = const [],
  List<Account> prepaidExpenseAccounts = const [],
  List<Account> deferredIncomeAccounts = const [],
  List<CategoryNode>? expenseTree,
  List<CategoryNode>? incomeTree,
  AmortizationPlanAppService? amortizationService,
  TransactionReadModel? editDetail,
  Map<String, Account>? accountsById,
  Widget formPage = const TransactionFormPage(),
}) async {
  final accountOptions = TransactionAccountOptions.fromAccounts(
    _uniqueAccounts([
      ...(settlementAccounts ?? [_account('cash')]),
      ...fundAccounts,
      ...advanceReceivableAccounts,
      ...ordinaryReceivableAccounts,
      ...prepaidExpenseAccounts,
      ...deferredIncomeAccounts,
    ]),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            key: const ValueKey('open-transaction-form'),
            onPressed: () => context.push('/form'),
            child: const Text('打开表单'),
          ),
        ),
      ),
      GoRoute(path: '/form', builder: (context, state) => formPage),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        bookingQuotesProvider.overrideWith(
          (ref) => Stream.value((checkedAt: null, quotes: exchangeQuotes)),
        ),
        testLedgerConfigurationOverride(),
        bookSelection == null
            ? bookSelectionTestOverride
            : bookSelectionViewModelProvider.overrideWith(bookSelection),
        bookListTestOverride,
        testAppDatabaseOverride(),
        transactionPostingAppServiceProvider.overrideWithValue(fakeService),
        if (amortizationService != null)
          amortizationPlanAppServiceProvider.overrideWithValue(
            amortizationService,
          ),
        advanceOrchestrationAppServiceProvider.overrideWithValue(
          _FakeExpenseSceneOrchestrationAppService(fakeService),
        ),
        transactionAccountOptionsProvider.overrideWithValue(
          AsyncData(accountOptions),
        ),
        if (editDetail != null) ...[
          transactionDetailProvider(
            editDetail.id,
          ).overrideWith((ref) => Stream.value(editDetail)),
          accountsByIdProvider.overrideWithValue(
            AsyncData(accountsById ?? const <String, Account>{}),
          ),
        ],
        categoryTreeProvider(AccountType.expense).overrideWith(
          (ref) => Stream.value(
            expenseTree ?? [CategoryNode(account: _category('food'))],
          ),
        ),
        categoryTreeProvider(AccountType.income).overrideWith(
          (ref) => Stream.value(incomeTree ?? const <CategoryNode>[]),
        ),
        tagListProvider.overrideWith((ref) => Stream.value(tags)),
        tagApplicationServiceProvider.overrideWithValue(
          TagApplicationService(
            repository: FakeTransactionTagRepository(),
            idGenerator: SequentialIdGenerator(prefix: 'tag'),
            transactionRunner: const _DirectTransactionRunner(),
          ),
        ),
        counterpartyListProvider.overrideWith(
          (ref) => Stream.value(counterparties),
        ),
        counterpartyApplicationServiceProvider.overrideWithValue(
          CounterpartyApplicationService(
            repository: FakeCounterpartyRepository(counterparties),
            idGenerator: SequentialIdGenerator(prefix: 'cp'),
            transactionRunner: const _DirectTransactionRunner(),
          ),
        ),
      ],
      child: MaterialApp.router(
        theme: SmartFlowTheme.light(),
        darkTheme: SmartFlowTheme.dark(),
        themeMode: themeMode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: textScaler),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('open-transaction-form')));
  await tester.pumpAndSettle();
}

class _DirectTransactionRunner implements TransactionRunner {
  const _DirectTransactionRunner();

  @override
  Future<T> run<T>(Future<T> Function() body) => body();
}

class _MultipleBooks extends BookSelectionViewModel {
  @override
  AsyncValue<BookSelectionState> build() {
    final daily = Book(id: Book.dailyId, name: Book.dailyName);
    return AsyncData(
      BookSelectionState(
        books: [
          daily,
          Book(id: 'travel', name: '旅行'),
        ],
        currentBook: daily,
      ),
    );
  }
}

Account _account(
  String id, {
  String? profileKey,
  Currency currency = Currency.cny,
}) {
  final profile =
      AccountProfileKind.fromKey(profileKey) ?? AccountProfileKind.fund;
  return Account(
    id: id,
    name: id,
    type: profile.accountType,
    subtype: profile.accountSubtype,
    profileKey: profile.key,
    balance: Money.zero(currency),
  );
}

Future<void> _setBookingRate(
  WidgetTester tester,
  Finder field,
  String rate,
) async {
  final original = tester.widget<BookingRateField>(field).original;
  final baseAmount = BookingRates(Currency.cny, {
    original.currency: Decimal.parse(rate).toRational(),
  }).book(original).baseAmount;
  final editRate = find.descendant(
    of: field,
    matching: find.byKey(const ValueKey('booking-base-amount')),
  );
  await tester.ensureVisible(editRate);
  await tester.pumpAndSettle();
  await tester.tap(editRate);
  await tester.pumpAndSettle();
  final dialog = find.byType(AlertDialog);
  await tester.enterText(
    find.descendant(of: dialog, matching: find.byType(TextFormField)),
    baseAmount.format(),
  );
  await tester.tap(find.descendant(of: dialog, matching: find.text('确认')));
  await tester.pumpAndSettle();
}

Future<void> _editFlowAmount(
  WidgetTester tester,
  Finder target,
  String value,
) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
  final dialog = find.byType(AlertDialog);
  await tester.enterText(
    find.descendant(of: dialog, matching: find.byType(TextFormField)),
    value,
  );
  await tester.tap(find.descendant(of: dialog, matching: find.text('确认')));
  await tester.pumpAndSettle();
}

List<Account> _uniqueAccounts(Iterable<Account> accounts) {
  return {
    for (final account in accounts) account.id: account,
  }.values.toList(growable: false);
}

Account _category(String id, {AccountType type = AccountType.expense}) {
  return Account(
    id: id,
    name: id,
    type: type,
    balance: const Money(minorUnits: 0, currency: Currency.cny),
  );
}

Finder _sceneItem(String groupId, String label) {
  return find.descendant(
    of: find.byKey(ValueKey('app-choice-grid-$groupId')),
    matching: find.text(label),
  );
}

TransactionReadModel _transactionDetail(
  String id, {
  Money amount = const Money(minorUnits: 1234, currency: Currency.cny),
  String note = 'note',
}) {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: id,
      businessPurpose: BusinessPurpose.dailyExpense,
      occurredAt: DateTime(2026, 1, 2, 8, 30),
      primaryAmount: amount,
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      note: note,
    ),
    createdAt: DateTime(2026, 1, 2, 8, 30),
    lines: [
      TransactionLine(
        id: '$id-category',
        transactionId: id,
        lineNo: 1,
        role: TransactionRole.category,
        accountId: 'food',
        amount: amount,
      ),
      TransactionLine(
        id: '$id-settlement',
        transactionId: id,
        lineNo: 2,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: amount,
      ),
    ],
  );
}

void _expectAllocationHeaderOrder(
  WidgetTester tester, {
  required Finder card,
  required String title,
  required String itemCount,
  required String status,
}) {
  final titleCenter = tester.getCenter(
    find.descendant(of: card, matching: find.text(title)),
  );
  final countCenter = tester.getCenter(
    find.descendant(of: card, matching: find.text(itemCount)),
  );
  final statusCenter = tester.getCenter(
    find.descendant(of: card, matching: find.text(status)),
  );

  expect((countCenter.dy - titleCenter.dy).abs(), lessThan(4));
  expect((statusCenter.dy - titleCenter.dy).abs(), lessThan(4));
  expect(countCenter.dx, greaterThan(titleCenter.dx));
  expect(statusCenter.dx, greaterThan(countCenter.dx));
}

class _FakeTransactionPostingAppService
    implements TransactionPostingAppService {
  final commands = <CreateExpenseCommand>[];
  final transferCommands = <CreateTransferCommand>[];

  @override
  Future<PostedTransactionResult> createExpense(
    CreateExpenseCommand command,
  ) async {
    commands.add(command);
    return const PostedTransactionResult(transactionId: 'transaction-1');
  }

  @override
  Future<PostedTransactionResult> adjustBalance(AdjustBalanceCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> adjustBalanceBy(
    AdjustBalanceByCommand command,
  ) => throw UnimplementedError();

  @override
  Future<PostedTransactionResult> settleAdvance(
    CreateAdvanceSettlementCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createBorrowing(
    CreateBorrowingCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createIncome(CreateIncomeCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createOpeningBalance(
    CreateOpeningBalanceCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createRefund(CreateRefundCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createAdvance(CreateAdvanceCommand command) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createAdvanceCollection(
    CreateAdvanceCollectionCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createRepayment(
    CreateRepaymentCommand command,
  ) {
    throw UnimplementedError();
  }

  @override
  Future<PostedTransactionResult> createTransfer(
    CreateTransferCommand command,
  ) async {
    transferCommands.add(command);
    return const PostedTransactionResult(transactionId: 'transfer-1');
  }
}

class _FakeAmortizationPlanAppService implements AmortizationPlanAppService {
  final commands = <CreateAmortizationPlanCommand>[];

  @override
  Future<String> createPlan(CreateAmortizationPlanCommand command) async {
    commands.add(command);
    return 'amortization-plan';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _FakeExpenseSceneOrchestrationAppService
    implements AdvanceOrchestrationAppService {
  _FakeExpenseSceneOrchestrationAppService(this.posting);

  final _FakeTransactionPostingAppService posting;
  final editCommands = <EditExpenseSceneWorkflowCommand>[];

  @override
  Future<String> createExpenseScene(
    CreateExpenseSceneWorkflowCommand command,
  ) async {
    if (command.target is! OrdinaryExpenseSceneTarget) {
      throw UnimplementedError('advance submission is not used in this test');
    }
    final result = await posting.createExpense(
      CreateExpenseCommand(
        bookingRates: command.bookingRates,
        amount: command.amount,
        categoryAllocations: command.categoryAllocations,
        settlementAllocations: command.settlementAllocations,
        occurredAt: command.occurredAt,
        postedAt: command.postedAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
        isExcludedFromStats: command.isExcludedFromStats,
        isExcludedFromBudget: command.isExcludedFromBudget,
        sourceKind: command.sourceKind,
        tagIds: command.tagIds,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> editExpenseScene(
    EditExpenseSceneWorkflowCommand command,
  ) async {
    if (command.target is! OrdinaryExpenseSceneTarget) {
      throw UnimplementedError('advance edit is not used in this test');
    }
    editCommands.add(command);
    return command.transactionId;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}
