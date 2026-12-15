import 'package:smartflow/core/money/currency.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/credit/credit_query_api.dart'
    as credit_query;
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/feature/credit/page/bill_repayment_form_page.dart';
import 'package:smartflow/feature/credit/provider/bill_query_providers.dart';
import 'package:smartflow/feature/credit/view_model/bill_repayment_form_view_model.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/shared/account_profile/account_selection_purpose.dart';

void main() {
  testWidgets(
    'missing rows display amounts and must be explicitly removed before save',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 1100));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final service = _FailingRepaymentAppService()
        ..editView = const BillRepaymentEditView(
          repaymentId: 'repayment',
          billId: 'bill',
          hasTransaction: false,
          allocations: [
            BillRepaymentEditAllocation(
              id: 'missing-1',
              billItemId: null,
              allocated: RepaymentAmountDto(
                principal: Money(minorUnits: 600, currency: Currency.cny),
                interest: Money(minorUnits: 0, currency: Currency.cny),
                fee: Money(minorUnits: 0, currency: Currency.cny),
                discount: Money(minorUnits: 0, currency: Currency.cny),
              ),
            ),
            BillRepaymentEditAllocation(
              id: 'missing-2',
              billItemId: null,
              allocated: RepaymentAmountDto(
                principal: Money(minorUnits: 400, currency: Currency.cny),
                interest: Money(minorUnits: 0, currency: Currency.cny),
                fee: Money(minorUnits: 0, currency: Currency.cny),
                discount: Money(minorUnits: 0, currency: Currency.cny),
              ),
            ),
          ],
        );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            testLedgerConfigurationOverride(),
            bookSelectionTestOverride,
            bookListTestOverride,
            billDetailProvider.overrideWith(
              (ref, id) async => _billDetailWithTwoConsumptionItems(),
            ),
            accountsForSelectionPurposeProvider.overrideWith(
              (ref, purpose) => Stream.value([
                _account('cash', AccountType.asset),
                _account('loan', AccountType.liability),
              ]),
            ),
            billRepaymentAppServiceProvider.overrideWithValue(service),
          ],
          child: const MaterialApp(
            home: BillRepaymentFormPage.edit(repaymentId: 'repayment'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('无明细'), findsNWidgets(2));
      expect(find.text('6.00'), findsWidgets);
      expect(find.text('4.00'), findsWidgets);
      await tester.ensureVisible(find.widgetWithText(FilledButton, '保存'));
      await tester.tap(find.widgetWithText(FilledButton, '保存'));
      await tester.pumpAndSettle();
      expect(find.text('存在无明细分项，请先移除并纠正还款分摊'), findsOneWidget);
      expect(service.editCommands, isEmpty);
      for (var i = 0; i < 2; i++) {
        await tester.ensureVisible(find.text('移除此分项').first);
        await tester.tap(find.text('移除此分项').first);
        await tester.pumpAndSettle();
      }
      expect(find.text('无明细'), findsNothing);
      await tester.ensureVisible(find.text('计算分摊'));
      await tester.tap(find.text('计算分摊'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.widgetWithText(FilledButton, '保存'));
      await tester.tap(find.widgetWithText(FilledButton, '保存'));
      await tester.pumpAndSettle();
      expect(
        service
            .editCommands
            .single
            .allocations
            .single
            .allocated
            .principal
            .minorUnits,
        1000,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows allocation review before saving and removes extra rows', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          billDetailProvider.overrideWith(
            (ref, id) async => _billDetailWithTwoConsumptionItems(),
          ),
          accountsForSelectionPurposeProvider.overrideWith(
            (ref, purpose) => Stream.value(switch (purpose) {
              AccountSelectionPurpose.repaymentSource => [
                _account('cash', AccountType.asset),
                _account('loan', AccountType.liability),
              ],
              _ => const <Account>[],
            }),
          ),
        ],
        child: const MaterialApp(home: BillRepaymentFormPage(billId: 'bill')),
      ),
    );
    await tester.pump();

    expect(find.text('分摊结果'), findsOneWidget);
    expect(find.text('计算分摊'), findsOneWidget);
    expect(find.text('生成交易'), findsOneWidget);
    expect(find.text('生成流水'), findsNothing);
    expect(find.text('明细'), findsOneWidget);
    expect(find.text('本'), findsOneWidget);
    expect(find.text('息'), findsOneWidget);
    expect(find.text('费'), findsOneWidget);
    expect(find.text('优'), findsOneWidget);
    expect(find.text('本期消费'), findsNWidgets(2));
    expect(find.byKey(const ValueKey('bill-item-1-principal')), findsOneWidget);
    expect(find.text('账单'), findsNothing);
    expect(find.text('剩余本金'), findsNothing);
    expect(find.text('实付'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('bill-item-1-principal')));
    await tester.pump();
    final editingCell = find.descendant(
      of: find.byKey(const ValueKey('bill-item-1-principal')),
      matching: find.byType(TextField),
    );
    await tester.enterText(editingCell, '30');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();

    expect(find.text('30.00'), findsWidgets);
  });

  testWidgets('saving commits the active allocation editor first', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final service = _FailingRepaymentAppService();
    final container = ProviderContainer(
      overrides: [
        testLedgerConfigurationOverride(),
        bookSelectionTestOverride,
        bookListTestOverride,
        billDetailProvider.overrideWith(
          (ref, id) async => _billDetailWithTwoConsumptionItems(),
        ),
        accountsForSelectionPurposeProvider.overrideWith(
          (ref, purpose) => Stream.value(switch (purpose) {
            AccountSelectionPurpose.repaymentSource => [
              _account('cash', AccountType.asset),
              _account('loan', AccountType.liability),
            ],
            _ => const <Account>[],
          }),
        ),
        billRepaymentAppServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: BillRepaymentFormPage(billId: 'bill')),
      ),
    );
    await tester.pumpAndSettle();

    final principalField = find.descendant(
      of: find.byWidgetPredicate(
        (widget) => widget is AppPlainTextFormRow && widget.label == '本金',
      ),
      matching: find.byType(TextField),
    );
    await tester.enterText(principalField, '80');
    await tester.tap(find.byKey(const ValueKey('bill-item-1-principal')));
    await tester.pump();
    final editingCell = find.descendant(
      of: find.byKey(const ValueKey('bill-item-1-principal')),
      matching: find.byType(TextField),
    );
    await tester.enterText(editingCell, '30');

    await tester.tap(find.widgetWithText(FilledButton, '保存'));
    await tester.pump();

    final state = container
        .read(
          billRepaymentFormViewModelProvider(
            const BillRepaymentFormArgs.create('bill'),
          ),
        )
        .value!;
    expect(
      state.manualAllocation('bill-item-1').principal,
      const Money(minorUnits: 3000, currency: Currency.cny),
    );
    final command = service.commands.single;
    final allocation = command.allocations.firstWhere(
      (candidate) => candidate.billItemId == 'bill-item-1',
    );
    expect(
      allocation.allocated.principal,
      const Money(minorUnits: 3000, currency: Currency.cny),
    );
  });

  testWidgets('shows contract names in installment allocation rows', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          billDetailProvider.overrideWith(
            (ref, id) async => _billDetailWithTwoInstallments(),
          ),
          accountsForSelectionPurposeProvider.overrideWith(
            (ref, purpose) => Stream.value(const <Account>[]),
          ),
        ],
        child: const MaterialApp(home: BillRepaymentFormPage(billId: 'bill')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('借呗'), findsOneWidget);
    expect(find.text('白条'), findsOneWidget);
    expect(find.text('借呗 第3期'), findsNothing);
  });
}

Account _account(String id, AccountType type) {
  return Account(
    id: id,
    name: id,
    type: type,
    balance: Money.zero(Currency.cny),
  );
}

credit_query.BillDetailReadModel _billDetailWithTwoConsumptionItems() {
  final period = credit_query.BillPeriod(year: 2026, month: 6);
  final summary = credit_query.BillSummaryReadModel(
    id: 'bill',
    accountId: 'loan',
    period: period,
    status: credit_query.BillStatus.billed,
    expectedPrincipal: const Money(minorUnits: 10000, currency: Currency.cny),
    expectedInterest: Money.zero(Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    pendingPrincipal: const Money(minorUnits: 10000, currency: Currency.cny),
    itemCount: 2,
    overdueItemCount: 0,
  );
  return credit_query.BillDetailReadModel(
    summary: summary,
    items: [
      credit_query.BillItemReadModel(
        id: 'bill-item-1',
        itemType: credit_query.BillItemType.consumption,
        status: credit_query.BillItemStatus.pending,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: const Money(
          minorUnits: 5000,
          currency: Currency.cny,
        ),
        expectedInterest: Money.zero(Currency.cny),
        expectedFee: Money.zero(Currency.cny),
        allocated: const credit_query.RepaymentAmountDto(
          principal: Money(minorUnits: 0, currency: Currency.cny),
          interest: Money(minorUnits: 0, currency: Currency.cny),
          fee: Money(minorUnits: 0, currency: Currency.cny),
          discount: Money(minorUnits: 0, currency: Currency.cny),
        ),
        isOverdue: false,
      ),
      credit_query.BillItemReadModel(
        id: 'bill-item-2',
        itemType: credit_query.BillItemType.consumption,
        status: credit_query.BillItemStatus.pending,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: const Money(
          minorUnits: 5000,
          currency: Currency.cny,
        ),
        expectedInterest: Money.zero(Currency.cny),
        expectedFee: Money.zero(Currency.cny),
        allocated: const credit_query.RepaymentAmountDto(
          principal: Money(minorUnits: 0, currency: Currency.cny),
          interest: Money(minorUnits: 0, currency: Currency.cny),
          fee: Money(minorUnits: 0, currency: Currency.cny),
          discount: Money(minorUnits: 0, currency: Currency.cny),
        ),
        isOverdue: false,
      ),
    ],
    repayments: const [],
  );
}

credit_query.BillDetailReadModel _billDetailWithTwoInstallments() {
  final period = credit_query.BillPeriod(year: 2026, month: 6);
  final summary = credit_query.BillSummaryReadModel(
    id: 'bill',
    accountId: 'loan',
    period: period,
    status: credit_query.BillStatus.billed,
    expectedPrincipal: const Money(minorUnits: 10000, currency: Currency.cny),
    expectedInterest: Money.zero(Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    pendingPrincipal: const Money(minorUnits: 10000, currency: Currency.cny),
    itemCount: 2,
    overdueItemCount: 0,
  );
  return credit_query.BillDetailReadModel(
    summary: summary,
    items: [
      credit_query.BillItemReadModel(
        id: 'bill-item-1',
        itemType: credit_query.BillItemType.installment,
        status: credit_query.BillItemStatus.pending,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: const Money(
          minorUnits: 5000,
          currency: Currency.cny,
        ),
        expectedInterest: Money.zero(Currency.cny),
        expectedFee: Money.zero(Currency.cny),
        allocated: const credit_query.RepaymentAmountDto(
          principal: Money(minorUnits: 0, currency: Currency.cny),
          interest: Money(minorUnits: 0, currency: Currency.cny),
          fee: Money(minorUnits: 0, currency: Currency.cny),
          discount: Money(minorUnits: 0, currency: Currency.cny),
        ),
        isOverdue: false,
        installmentType: credit_query.InstallmentType.disbursement,
        contractName: '借呗',
        periodNo: 3,
      ),
      credit_query.BillItemReadModel(
        id: 'bill-item-2',
        itemType: credit_query.BillItemType.installment,
        status: credit_query.BillItemStatus.pending,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: const Money(
          minorUnits: 5000,
          currency: Currency.cny,
        ),
        expectedInterest: Money.zero(Currency.cny),
        expectedFee: Money.zero(Currency.cny),
        allocated: const credit_query.RepaymentAmountDto(
          principal: Money(minorUnits: 0, currency: Currency.cny),
          interest: Money(minorUnits: 0, currency: Currency.cny),
          fee: Money(minorUnits: 0, currency: Currency.cny),
          discount: Money(minorUnits: 0, currency: Currency.cny),
        ),
        isOverdue: false,
        installmentType: credit_query.InstallmentType.purchase,
        contractName: '白条',
        periodNo: 2,
      ),
    ],
    repayments: const [],
  );
}

class _FailingRepaymentAppService implements BillRepaymentAppService {
  final commands = <CreateBillRepaymentCommand>[];
  final editCommands = <EditBillRepaymentCommand>[];
  BillRepaymentEditView? editView;

  @override
  Future<BillRepaymentEditView?> loadBillRepaymentEditView(String id) async =>
      editView;

  @override
  Future<CreateRepaymentResult> editBillRepayment(
    EditBillRepaymentCommand command,
  ) async {
    editCommands.add(command);
    throw Exception('stop after capturing the command');
  }

  @override
  Future<CreateRepaymentResult> createBillRepayment(
    CreateBillRepaymentCommand command,
  ) async {
    commands.add(command);
    throw Exception('stop after capturing the command');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
