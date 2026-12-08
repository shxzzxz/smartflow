import 'package:smartflow/core/money/currency.dart';
import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/orchestration/orchestration_command_api.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_error_code.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/advance/advance_edit_form_view_model.dart';
import 'package:smartflow/shared/account_profile/account_selection_purpose.dart';
import '../../../helper/fake_advance_case_repository.dart';

void main() {
  test('rejects a cleared receipt allocation without submitting', () async {
    final editService = _FakeAdvanceEditOrchestrationService();
    final container = _container(editService: editService);
    final provider = advanceEditFormViewModelProvider('receipt');
    await container.read(provider.future);
    final notifier = container.read(provider.notifier);
    notifier.setSettlementAllocations(const []);

    final outcome = await notifier.submit(
      bookingRates: testBookingRates(),
      amountText: '45',
      noteText: '',
    );

    expect(outcome, isA<SubmitFailure>());
    expect(editService.receiptCommands, isEmpty);
  });

  test(
    'loads receipt mode and submits receipt edit without mode switching',
    () async {
      final editService = _FakeAdvanceEditOrchestrationService();
      final container = _container(editService: editService);

      final state = await container.read(
        advanceEditFormViewModelProvider('receipt').future,
      );

      expect(state.status, AdvanceEditFormStatus.loaded);
      expect(state.kind, AdvanceEditKind.receipt);
      expect(state.parentTransactionId, 'parent');
      expect(state.amountText, '40');
      expect(
        state.outstandingBeforeTransaction,
        const Money(minorUnits: 10000, currency: Currency.cny),
      );
      expect(state.receiveAccountId, 'bank');
      expect(state.noteText, 'original receipt');

      final outcome = await container
          .read(advanceEditFormViewModelProvider('receipt').notifier)
          .submit(
            bookingRates: testBookingRates(),
            amountText: '45',
            noteText: '',
          );

      expect(outcome, isA<SubmitSuccess>());
      expect(editService.closeCommands, isEmpty);
      final command = editService.receiptCommands.single;
      expect(command.transactionId, 'receipt');
      expect(
        command.amount,
        const Money(minorUnits: 4500, currency: Currency.cny),
      );
      expect(command.receivableAccountId, 'receivable');
      expect(command.settlementAllocations!.single.accountId, 'bank');
      expect(command.occurredAt, DateTime(2026, 7, 2, 9));
      expect(command.note, isA<PatchClear<String?>>());
    },
  );

  test('receipt edit remaining includes refunds', () async {
    final container = _container(includeRefund: true);

    final state = await container.read(
      advanceEditFormViewModelProvider('receipt').future,
    );

    expect(state.status, AdvanceEditFormStatus.loaded);
    expect(
      state.outstandingBeforeTransaction,
      const Money(minorUnits: 8000, currency: Currency.cny),
    );
  });

  test('blocks receipt editing after advance close', () async {
    final container = _container(closed: true);

    final state = await container.read(
      advanceEditFormViewModelProvider('receipt').future,
    );

    expect(state.status, AdvanceEditFormStatus.notEditable);
    expect(state.kind, AdvanceEditKind.receipt);
  });

  test(
    'keeps close mode fixed and allows zero amount without receive account',
    () async {
      final editService = _FakeAdvanceEditOrchestrationService();
      final container = _container(
        closed: true,
        editService: editService,
        includeClose: true,
      );

      final state = await container.read(
        advanceEditFormViewModelProvider('close').future,
      );

      expect(state.status, AdvanceEditFormStatus.loaded);
      expect(state.kind, AdvanceEditKind.close);
      expect(state.amountText, '0');
      expect(
        state.outstandingBeforeTransaction,
        const Money(minorUnits: 6000, currency: Currency.cny),
      );
      expect(state.receiveAccountId, isNull);
      expect(state.settlementAllocations, isEmpty);

      final outcome = await container
          .read(advanceEditFormViewModelProvider('close').notifier)
          .submit(
            bookingRates: testBookingRates(),
            amountText: '0',
            noteText: 'updated close',
          );

      expect(outcome, isA<SubmitSuccess>());
      expect(editService.receiptCommands, isEmpty);
      final command = editService.closeCommands.single;
      expect(command.transactionId, 'close');
      expect(command.actualReceivedAmount, Money.zero(Currency.cny));
      expect(command.receivableAccountId, 'receivable');
      expect(command.settlementAllocations!.single.accountId, 'receivable');
      expect(command.note, isA<PatchSet<String?>>());
      expect((command.note as PatchSet<String?>).value, 'updated close');
    },
  );

  test(
    'zero amount close replaces the original receive account with receivable',
    () async {
      final editService = _FakeAdvanceEditOrchestrationService();
      final container = _container(
        closed: true,
        editService: editService,
        includeClose: true,
        closeHasReceiveAccount: true,
      );

      final state = await container.read(
        advanceEditFormViewModelProvider('close').future,
      );

      expect(state.receiveAccountId, 'bank');

      final outcome = await container
          .read(advanceEditFormViewModelProvider('close').notifier)
          .submit(
            bookingRates: testBookingRates(),
            amountText: '0',
            noteText: '',
          );

      expect(outcome, isA<SubmitSuccess>());
      final command = editService.closeCommands.single;
      expect(command.actualReceivedAmount, Money.zero(Currency.cny));
      expect(command.settlementAllocations!.single.accountId, 'receivable');
    },
  );

  test(
    'edit loads bad-debt allocation from its expense classification',
    () async {
      final editService = _FakeAdvanceEditOrchestrationService();
      final container = _container(
        closed: true,
        editService: editService,
        includeClose: true,
        closeBadDebt: true,
      );

      final state = await container.read(
        advanceEditFormViewModelProvider('close').future,
      );

      expect(state.shortfallKind, AdvanceShortfallKind.badDebt);
      expect(state.gapExpenseAllocations, isEmpty);

      final outcome = await container
          .read(advanceEditFormViewModelProvider('close').notifier)
          .submit(
            bookingRates: testBookingRates(),
            amountText: '0',
            noteText: '',
          );

      expect(outcome, isA<SubmitSuccess>());
      final command = editService.closeCommands.single;
      expect(command.shortfallKind, AdvanceShortfallKind.badDebt);
      expect(command.gapExpenseAllocations, isEmpty);
    },
  );

  test('maps AppException to submit failure', () async {
    final editService = _FakeAdvanceEditOrchestrationService(
      exception: BusinessException(
        LedgerErrorCode.transactionNotEditable,
        message: '报销当前不可编辑',
      ),
    );
    final container = _container(editService: editService);
    final provider = advanceEditFormViewModelProvider('receipt');
    await container.read(provider.future);

    final outcome = await container
        .read(provider.notifier)
        .submit(
          bookingRates: testBookingRates(),
          amountText: '45',
          noteText: '',
        );

    expect(outcome, isA<SubmitFailure>());
    final failure = outcome as SubmitFailure;
    expect(failure.error.code, LedgerErrorCode.transactionNotEditable.code);
    expect(failure.error.message, '报销当前不可编辑');
    expect(container.read(provider).requireValue.submitting, isFalse);
  });

  test('maps regular Exception to unknown submit failure', () async {
    final editService = _FakeAdvanceEditOrchestrationService(
      exception: Exception('database failed'),
    );
    final container = _container(editService: editService);
    final provider = advanceEditFormViewModelProvider('receipt');
    await container.read(provider.future);

    final outcome = await container
        .read(provider.notifier)
        .submit(
          bookingRates: testBookingRates(),
          amountText: '45',
          noteText: '',
        );

    expect(outcome, isA<SubmitFailure>());
    expect((outcome as SubmitFailure).error.code, 'unknown');
    expect(container.read(provider).requireValue.submitting, isFalse);
  });
}

ProviderContainer _container({
  bool closed = false,
  bool includeRefund = false,
  bool includeClose = false,
  bool closeHasReceiveAccount = false,
  bool closeBadDebt = false,
  _FakeAdvanceEditOrchestrationService? editService,
}) {
  final cash = _account('cash');
  final bank = _account('bank');
  final receivable = _account('receivable');
  final expense = _account('expense', type: AccountType.expense);
  final accounts = {
    'cash': cash,
    'bank': bank,
    'receivable': receivable,
    'expense': expense,
  };
  final container = ProviderContainer(
    overrides: [
      testLedgerConfigurationOverride(),
      bookSelectionTestOverride,
      bookListTestOverride,
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.settlement,
      ).overrideWithValue(AsyncData([cash, bank])),
      accountsByIdProvider.overrideWithValue(AsyncData(accounts)),
      transactionDetailProvider('parent').overrideWithValue(
        AsyncData(_parentDetail(closed: closed, includeRefund: includeRefund)),
      ),
      transactionDetailProvider(
        'receipt',
      ).overrideWithValue(AsyncData(_receiptDetail())),
      if (includeClose)
        transactionDetailProvider('close').overrideWithValue(
          AsyncData(
            _closeDetail(
              actualReceivedMinorUnits: closeHasReceiveAccount ? 1000 : 0,
              badDebt: closeBadDebt,
            ),
          ),
        ),
      advanceOrchestrationAppServiceProvider.overrideWithValue(
        editService ?? _FakeAdvanceEditOrchestrationService(),
      ),
      advanceCaseRepositoryProvider.overrideWithValue(
        FakeAdvanceCaseRepository(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

TransactionReadModel _parentDetail({
  required bool closed,
  bool includeRefund = false,
}) {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'parent',
      businessPurpose: BusinessPurpose.advance,
      occurredAt: DateTime(2026, 7, 1),
      primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      lines: _advanceLines,
    ),
    createdAt: DateTime(2026, 7, 1),
    lines: _advanceLines,
    refundSummary: RefundSummary(
      refundedTotal: Money(
        minorUnits: includeRefund ? 2000 : 0,
        currency: Currency.cny,
      ),
      originalCategoryAllocations: const [
        AccountAmountAllocation(
          accountId: 'expense',
          amount: Money(minorUnits: 10000, currency: Currency.cny),
        ),
      ],
      refundedCategoryAllocations: const [],
    ),
    advanceSummary: AdvanceSummary(
      advanceAmount: const Money(minorUnits: 10000, currency: Currency.cny),
      refundedAmount: Money(
        minorUnits: includeRefund ? 2000 : 0,
        currency: Currency.cny,
      ),
      receivedAmount: closed
          ? Money.zero(Currency.cny)
          : const Money(minorUnits: 4000, currency: Currency.cny),
      outstanding: closed
          ? Money.zero(Currency.cny)
          : Money(
              minorUnits: 10000 - (includeRefund ? 2000 : 0) - 4000,
              currency: Currency.cny,
            ),
      isClosed: closed,
      advanceRefundedAmount: const Money(minorUnits: 0, currency: Currency.cny),
      gapAmount: const Money(minorUnits: 0, currency: Currency.cny),
    ),
    children: [
      if (!closed)
        TransactionReadModel(
          bookingRates: testBookingRates(),
          id: 'receipt-child',
          parentTransactionId: 'parent',
          businessPurpose: BusinessPurpose.advanceCollection,
          occurredAt: DateTime(2026, 7, 2),
          primaryAmount: const Money(minorUnits: 4000, currency: Currency.cny),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          lines: [
            _line(
              'receipt-child',
              1,
              TransactionRole.settlementIn,
              4000,
              'bank',
            ),
          ],
        ),
      if (includeRefund)
        TransactionReadModel(
          bookingRates: testBookingRates(),
          id: 'refund-child',
          parentTransactionId: 'parent',
          businessPurpose: BusinessPurpose.refund,
          occurredAt: DateTime(2026, 7, 2),
          primaryAmount: const Money(minorUnits: 2000, currency: Currency.cny),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          lines: [
            _line(
              'refund-child',
              1,
              TransactionRole.settlementIn,
              2000,
              'bank',
            ),
          ],
        ),
      if (closed)
        TransactionReadModel(
          bookingRates: testBookingRates(),
          id: 'close-child',
          parentTransactionId: 'parent',
          businessPurpose: BusinessPurpose.advanceSettlement,
          occurredAt: DateTime(2026, 7, 3),
          primaryAmount: Money.zero(Currency.cny),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
          lines: [
            _line('close-child', 1, TransactionRole.settlementIn, 0, 'bank'),
          ],
        ),
    ],
  );
}

TransactionReadModel _receiptDetail() {
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'receipt',
      parentTransactionId: 'parent',
      businessPurpose: BusinessPurpose.advanceCollection,
      occurredAt: DateTime(2026, 7, 2, 9),
      primaryAmount: const Money(minorUnits: 4000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      note: 'original receipt',
    ),
    createdAt: DateTime(2026, 7, 2, 9),
    lines: const [
      TransactionLine(
        id: 'receipt-in',
        transactionId: 'receipt',
        lineNo: 1,
        role: TransactionRole.settlementIn,
        accountId: 'bank',
        amount: Money(minorUnits: 4000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'receipt-receivable',
        transactionId: 'receipt',
        lineNo: 2,
        role: TransactionRole.receivable,
        accountId: 'receivable',
        amount: Money(minorUnits: 4000, currency: Currency.cny),
      ),
    ],
  );
}

TransactionReadModel _closeDetail({
  required int actualReceivedMinorUnits,
  bool badDebt = false,
}) {
  final gapExpenseMinorUnits = 6000 - actualReceivedMinorUnits;
  final lines = [
    _line(
      'close',
      1,
      TransactionRole.settlementIn,
      actualReceivedMinorUnits,
      'bank',
    ),
    _line('close', 2, TransactionRole.receivable, 6000, 'receivable'),
    if (gapExpenseMinorUnits > 0)
      _line(
        'close',
        3,
        badDebt
            ? TransactionRole.advanceBadDebtExpense
            : TransactionRole.advanceSelfBorne,
        gapExpenseMinorUnits,
        badDebt ? null : 'expense',
      ),
  ];
  return TransactionReadModel.fromTransaction(
    transaction: Transaction(
      bookingRates: testBookingRates(),
      id: 'close',
      parentTransactionId: 'parent',
      businessPurpose: BusinessPurpose.advanceSettlement,
      occurredAt: DateTime(2026, 7, 3, 10),
      primaryAmount: const Money(minorUnits: 6000, currency: Currency.cny),
      isExcludedFromStats: false,
      isExcludedFromBudget: false,
      sourceKind: SourceKind.manual,
      note: 'original close',
      lines: lines,
    ),
    createdAt: DateTime(2026, 7, 3, 10),
    lines: lines,
  );
}

TransactionLine _line(
  String transactionId,
  int lineNo,
  TransactionRole type,
  int amount, [
  String? accountId,
]) {
  return TransactionLine(
    id: '$transactionId-$lineNo',
    transactionId: transactionId,
    lineNo: lineNo,
    role: type,
    accountId: accountId,
    amount: Money(minorUnits: amount, currency: Currency.cny),
  );
}

Account _account(String id, {AccountType type = AccountType.asset}) {
  return Account(
    id: id,
    name: id,
    type: type,
    balance: Money.zero(Currency.cny),
  );
}

class _FakeAdvanceEditOrchestrationService
    implements AdvanceOrchestrationAppService {
  _FakeAdvanceEditOrchestrationService({this.exception});

  final Object? exception;
  final receiptCommands = <EditAdvanceCollectionWorkflowCommand>[];
  final closeCommands = <EditAdvanceSettlementWorkflowCommand>[];

  @override
  Future<String> editCollection(
    EditAdvanceCollectionWorkflowCommand command,
  ) async {
    if (exception != null) throw exception!;
    receiptCommands.add(command);
    return 'receipt';
  }

  @override
  Future<String> editSettlement(
    EditAdvanceSettlementWorkflowCommand command,
  ) async {
    if (exception != null) throw exception!;
    closeCommands.add(command);
    return 'close';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

const _advanceLines = [
  TransactionLine(
    id: 'advance-category',
    transactionId: 'parent',
    lineNo: 1,
    role: TransactionRole.advanceExpenseCategory,
    accountId: 'expense',
    amount: Money(minorUnits: 10000, currency: Currency.cny),
  ),
  TransactionLine(
    id: 'advance-out',
    transactionId: 'parent',
    lineNo: 2,
    role: TransactionRole.settlementOut,
    accountId: 'cash',
    amount: Money(minorUnits: 10000, currency: Currency.cny),
  ),
  TransactionLine(
    id: 'advance-receivable',
    transactionId: 'parent',
    lineNo: 3,
    role: TransactionRole.receivable,
    accountId: 'receivable',
    amount: Money(minorUnits: 10000, currency: Currency.cny),
  ),
];
