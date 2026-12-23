import 'dart:async';

import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/book_selection_override.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_command_api.dart' as credit;
import 'package:smartflow/application/credit/credit_query_api.dart'
    as credit_query;
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/orchestration/orchestration_command_api.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_error_code.dart';
import 'package:smartflow/feature/credit/provider/bill_query_providers.dart';
import 'package:smartflow/feature/credit/provider/credit_account_query_providers.dart';
import 'package:smartflow/feature/credit/provider/installment_query_providers.dart';
import 'package:smartflow/feature/credit/view_model/bill_conversion_installment_form_view_model.dart';
import 'package:smartflow/feature/credit/view_model/installment_terms_draft.dart';
import 'package:smartflow/feature/credit/view_model/loan_configuration_view_model.dart';
import 'package:smartflow/feature/credit/presentation/bill_repayment_allocation.dart';
import 'package:smartflow/feature/credit/presentation/bill_repayment_presentation.dart';
import 'package:smartflow/feature/credit/view_model/bill_repayment_form_view_model.dart';
import 'package:smartflow/feature/credit/view_model/installment_repayment_form_view_model.dart';
import 'package:smartflow/feature/credit/view_model/repayment_form_view_model.dart';
import 'package:smartflow/feature/credit/view_model/unattributed_repayment_form_view_model.dart';
import 'package:smartflow/feature/shared/provider/ledger_query_providers.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/refund/refund_form_view_model.dart';
import 'package:smartflow/feature/transaction/view_model/transaction_form/advance/advance_form_view_model.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';
import 'package:smartflow/shared/account_profile/account_selection_purpose.dart';
import 'package:smartflow/feature/shared/provider/tag_providers.dart';
import 'package:rational/rational.dart';

void main() {
  test('repayment refreshes tag options without resetting the draft', () async {
    const travel = TagView(
      id: 'travel',
      name: '旅行',
      sortOrder: 0,
      usageCount: 0,
    );
    const work = TagView(id: 'work', name: '工作', sortOrder: 1, usageCount: 0);
    final tags = StreamController<List<TagView>>();
    addTearDown(tags.close);
    final container = _container(tags: tags.stream);
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'payable'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    tags.add([travel]);
    expect((await container.read(provider.future)).tags, [travel]);
    final occurredAt = DateTime(2026, 8, 20);
    container.read(provider.notifier)
      ..setOccurredAt(occurredAt)
      ..setTagIds({'travel'});
    tags.add([travel, work]);
    await container.pump();
    final updated = await container.read(provider.future);
    expect(updated.tags, [travel, work]);
    expect(updated.selectedTagIds, {'travel'});
    expect(updated.occurredAt, occurredAt);
  });

  test('repayment form creates ledger repayment command', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'payable'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final viewModel = container.read(provider.notifier)
      ..setPaidFromAccountId('cash');

    final outcome = await viewModel.submit(
      principalText: '12.34',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    expect(
      repayment.posting.repaymentCommands.single.principal,
      const Money(minorUnits: 1234, currency: Currency.cny),
    );
    expect(
      repayment.posting.repaymentCommands.single.liabilityAccountId,
      'payable',
    );
    expect(
      repayment.posting.repaymentCommands.single.paidFromAccountId,
      'cash',
    );
  });

  test(
    'repayment form parses foreign amounts and forwards booking rates',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(
        repaymentAppService: repayment,
        accountCurrency: Currency.usd,
        sourceCurrency: Currency.usd,
      );
      final provider = repaymentFormViewModelProvider(
        const RepaymentFormArgs(liabilityAccountId: 'payable'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final state = await container.read(provider.future);
      expect(state.currency, Currency.usd);
      expect(state.repaymentAccounts.map((account) => account.id), [
        'cash',
        'company',
      ]);

      container
          .read(
            container.read(provider.notifier).bookingRatesFor(state).notifier,
          )
          .confirm(Rational.fromInt(7));

      final outcome = await container
          .read(provider.notifier)
          .submit(
            principalText: '12.34',
            interestText: '',
            feeText: '',
            discountText: '',
            noteText: '',
          );

      expect(outcome, isA<SubmitSuccess>());
      final command = repayment.posting.repaymentCommands.single;
      expect(
        command.principal,
        const Money(minorUnits: 1234, currency: Currency.usd),
      );
      expect(command.bookingRates.rates[Currency.usd], Rational.fromInt(7));
    },
  );

  test('repayment form excludes other-currency funding accounts', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(
      repaymentAppService: repayment,
      accountCurrency: Currency.usd,
      sourceCurrency: Currency.cny,
    );
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'payable'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    final state = await container.read(provider.future);
    expect(state.repaymentAccounts, isEmpty);

    container
        .read(container.read(provider.notifier).bookingRatesFor(state).notifier)
        .confirm(Rational.fromInt(7));

    final outcome = await container
        .read(provider.notifier)
        .submit(
          principalText: '1.00',
          interestText: '',
          feeText: '',
          discountText: '',
          noteText: '',
        );

    expect(outcome, isA<SubmitFailure>());
    expect(repayment.posting.repaymentCommands, isEmpty);
  });

  test('repayment form allows interest-only payment', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'payable'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final viewModel = container.read(provider.notifier)
      ..setPaidFromAccountId('cash');

    final outcome = await viewModel.submit(
      principalText: '0',
      interestText: '1',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    final command = repayment.posting.repaymentCommands.single;
    expect(command.principal, Money.zero(Currency.cny));
    expect(
      command.interest,
      const Money(minorUnits: 100, currency: Currency.cny),
    );
  });

  test('repayment form rejects zero cash payment', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'payable'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final viewModel = container.read(provider.notifier)
      ..setPaidFromAccountId('cash');

    final outcome = await viewModel.submit(
      principalText: '0',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitFailure>());
    expect(repayment.posting.repaymentCommands, isEmpty);
  });

  test('repayment form maps business exception to failure', () async {
    final repayment = _FakeRepaymentAppService(
      exception: BusinessException(
        LedgerErrorCode.transactionInvalidCommand,
        message: '账务拒绝了还款',
      ),
    );
    final container = _container(repaymentAppService: repayment);
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'payable'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final viewModel = container.read(provider.notifier)
      ..setPaidFromAccountId('cash');

    final outcome = await viewModel.submit(
      principalText: '99',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitFailure>());
    expect(
      (outcome as SubmitFailure).error.code,
      LedgerErrorCode.transactionInvalidCommand.code,
    );
  });

  test('repayment form excludes credit accounts from payable entry', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(liabilityAccountId: 'card'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);

    expect(state.status, RepaymentFormLoadStatus.notEditable);
    expect(
      state.liabilityAccounts.map((account) => account.id),
      isNot(contains('card')),
    );
  });

  test('repayment edit loads and submits through ledger', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(
      repaymentAppService: repayment,
      transactionDetail: _repaymentDetail(),
      editTagIds: const {'tag-trip'},
    );
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(editTransactionId: 'repayment-transaction'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    expect(state.status, RepaymentFormLoadStatus.loaded);
    expect(state.principalText, '50.00');
    expect(state.interestText, '2.00');
    expect(state.liabilityAccountId, 'payable');
    expect(state.paidFromAccountId, 'cash');
    expect(state.selectedTagIds, {'tag-trip'});

    final viewModel = container.read(provider.notifier)
      ..setPaidFromAccountId('company')
      ..setOccurredAt(DateTime(2026, 10, 21, 10));
    final outcome = await viewModel.submit(
      principalText: '40',
      interestText: '',
      feeText: '1',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    final command = repayment.editing.repaymentCommands.single;
    expect(command.transactionId, 'repayment-transaction');
    expect(
      command.principal,
      const Money(minorUnits: 4000, currency: Currency.cny),
    );
    expect(command.paidFromAccountId, 'company');
    expect(command.occurredAt, DateTime(2026, 10, 21, 10));
    expect(command.tagIds, {'tag-trip'});
    expect(command.interest, isA<PatchSet<Money?>>());
    expect((command.interest as PatchSet<Money?>).value, isNull);
    expect(command.fee, isA<PatchSet<Money?>>());
    expect(
      (command.fee as PatchSet<Money?>).value,
      const Money(minorUnits: 100, currency: Currency.cny),
    );
    expect(command.note, isA<PatchClear<String?>>());
  });

  test('repayment edit failure preserves loaded form values', () async {
    final repayment = _FakeRepaymentAppService(
      editException: BusinessException(
        LedgerErrorCode.transactionInvalidCommand,
        message: '保存失败',
      ),
    );
    final container = _container(
      repaymentAppService: repayment,
      transactionDetail: _repaymentDetail(),
    );
    final provider = repaymentFormViewModelProvider(
      const RepaymentFormArgs(editTransactionId: 'repayment-transaction'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);

    final outcome = await container
        .read(provider.notifier)
        .submit(
          principalText: '99',
          interestText: '',
          feeText: '',
          discountText: '',
          noteText: '不应保存',
        );

    expect(outcome, isA<SubmitFailure>());
    final state = container.read(provider).requireValue;
    expect(state.principalText, '50.00');
    expect(state.interestText, '2.00');
    expect(state.noteText, '原备注');
    expect(state.submitting, isFalse);
  });

  test(
    'credit repayment transaction is not editable through payable form',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(
        repaymentAppService: repayment,
        transactionDetail: _repaymentDetail(liabilityAccountId: 'card'),
      );
      final provider = repaymentFormViewModelProvider(
        const RepaymentFormArgs(editTransactionId: 'repayment-transaction'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      final state = await container.read(provider.future);

      expect(state.status, RepaymentFormLoadStatus.notEditable);
    },
  );

  test(
    'installment prepayment submits through repayment app service',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(repaymentAppService: repayment);
      final provider = installmentRepaymentFormViewModelProvider(
        const InstallmentRepaymentFormArgs(contractId: 'contract'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      final state = await container.read(provider.future);
      final notifier = container.read(provider.notifier);
      final outcome = await notifier.submit(
        principalText: '10',
        interestText: '',
        feeText: '',
        discountText: '1',
        noteText: '',
      );

      expect(state.principalText, '100');
      expect(outcome, isA<SubmitSuccess>());
      expect(repayment.prepaymentCommands.single.contractId, 'contract');
      expect(
        repayment.prepaymentCommands.single.amount.principal,
        const Money(minorUnits: 1000, currency: Currency.cny),
      );
      expect(
        repayment.prepaymentCommands.single.amount.discount,
        const Money(minorUnits: 100, currency: Currency.cny),
      );
      expect(
        repayment.prepaymentCommands.single.transactionInfo!.paidFromAccountId,
        'cash',
      );
    },
  );

  test('installment prepayment allows interest-only payment', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = installmentRepaymentFormViewModelProvider(
      const InstallmentRepaymentFormArgs(contractId: 'contract'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final notifier = container.read(provider.notifier);

    final outcome = await notifier.submit(
      principalText: '0',
      interestText: '1',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    final amount = repayment.prepaymentCommands.single.amount;
    expect(amount.principal, Money.zero(Currency.cny));
    expect(
      amount.interest,
      const Money(minorUnits: 100, currency: Currency.cny),
    );
  });

  test('bill repayment form submits remaining bill allocation', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.create('bill'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    final outcome = await container
        .read(provider.notifier)
        .submit(
          principalText: state.principalText,
          interestText: state.interestText,
          feeText: state.feeText,
          discountText: state.discountText,
          noteText: state.noteText,
        );

    expect(state.principalText, '60.00');
    expect(state.interestText, '2.00');
    expect(state.feeText, '1.00');
    expect(outcome, isA<SubmitSuccess>(), reason: outcome.toString());
    final command = repayment.billRepaymentCommands.single;
    expect(command.billId, 'bill');
    expect(command.transactionInfo!.paidFromAccountId, 'cash');
    expect(command.allocations, hasLength(1));
    expect(command.allocations.single.billItemId, 'bill-item');
    expect(
      command.allocations.single.allocated.principal,
      const Money(minorUnits: 6000, currency: Currency.cny),
    );
    expect(
      command.allocations.single.allocated.interest,
      const Money(minorUnits: 200, currency: Currency.cny),
    );
    expect(
      command.allocations.single.allocated.fee,
      const Money(minorUnits: 100, currency: Currency.cny),
    );
  });

  test(
    'bill repayment allocates JPY values and includes the current rate',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(
        repaymentAppService: repayment,
        accountCurrency: Currency.jpy,
        sourceCurrency: Currency.jpy,
        billDetail: _billDetail(currency: Currency.jpy),
      );
      final provider = billRepaymentFormViewModelProvider(
        const BillRepaymentFormArgs.create('bill'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final state = await container.read(provider.future);
      final viewModel = container.read(provider.notifier);
      viewModel.calculateAllocation(
        principalText: '1000',
        interestText: '0',
        feeText: '0',
        discountText: '0',
      );

      container
          .read(
            container
                .read(provider.notifier)
                .bookingRatesFor(container.read(provider).requireValue)
                .notifier,
          )
          .confirm(Rational(BigInt.one, BigInt.from(20)));

      final outcome = await viewModel.submit(
        principalText: '1000',
        interestText: '0',
        feeText: '0',
        discountText: '0',
        noteText: '',
      );

      expect(state.currency, Currency.jpy);
      expect(state.principalText, '6000');
      if (outcome case SubmitFailure(:final error)) fail(error.message);
      expect(outcome, isA<SubmitSuccess>(), reason: outcome.toString());
      final command = repayment.billRepaymentCommands.single;
      expect(
        command.allocations.single.allocated.principal,
        const Money(minorUnits: 1000, currency: Currency.jpy),
      );
      expect(
        command.transactionInfo!.bookingRates.rates[Currency.jpy],
        Rational(BigInt.one, BigInt.from(20)),
      );
    },
  );

  test(
    'bill repayment form keeps settled bill items for remaining interest',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(
        repaymentAppService: repayment,
        billDetail: _settledInterestOnlyBillDetail(),
      );
      final provider = billRepaymentFormViewModelProvider(
        const BillRepaymentFormArgs.create('bill'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      final state = await container.read(provider.future);
      expect(state.isLoaded, isTrue);
      expect(state.lines.single.billItemId, 'bill-item');
      expect(state.principalText, '0.00');
      expect(state.interestText, '10.00');

      final outcome = await container
          .read(provider.notifier)
          .submit(
            principalText: state.principalText,
            interestText: state.interestText,
            feeText: state.feeText,
            discountText: state.discountText,
            noteText: '',
          );

      expect(outcome, isA<SubmitSuccess>());
      final allocation = repayment.billRepaymentCommands.single.allocations;
      expect(allocation.single.allocated.principal, Money.zero(Currency.cny));
      expect(
        allocation.single.allocated.interest,
        const Money(minorUnits: 1000, currency: Currency.cny),
      );
    },
  );

  test('bill repayment form can submit without ledger transaction', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.create('bill'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    final outcome =
        await (container.read(
          provider.notifier,
        )..setCreateTransaction(false)).submit(
          principalText: state.principalText,
          interestText: state.interestText,
          feeText: state.feeText,
          discountText: state.discountText,
          noteText: state.noteText,
        );

    expect(outcome, isA<SubmitSuccess>());
    expect(repayment.billRepaymentCommands.single.transactionInfo, isNull);
    expect(repayment.billRepaymentCommands.single.repaymentDate, isNotNull);
  });

  test('bill repayment form allows interest-only allocation', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.create('bill'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    await container.read(provider.future);
    final notifier = container.read(provider.notifier)
      ..setManualAllocationAmount(
        billItemId: 'bill-item',
        principal: Money.zero(Currency.cny),
        interest: const Money(minorUnits: 200, currency: Currency.cny),
        fee: Money.zero(Currency.cny),
      );
    final outcome = await notifier.submit(
      principalText: '0',
      interestText: '2',
      feeText: '0',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    final allocation =
        repayment.billRepaymentCommands.single.allocations.single;
    expect(allocation.allocated.principal, Money.zero(Currency.cny));
    expect(
      allocation.allocated.interest,
      const Money(minorUnits: 200, currency: Currency.cny),
    );
  });

  test('bill repayment edit form restores discount total', () async {
    final repayment = _FakeRepaymentAppService(
      editView: credit.BillRepaymentEditView(
        repaymentId: 'repayment',
        billId: 'bill',
        allocations: [
          credit.BillRepaymentEditAllocation(
            id: 'repayment-item',
            billItemId: 'bill-item',
            allocated: const credit.RepaymentAmountDto(
              principal: Money(minorUnits: 1000, currency: Currency.cny),
              interest: Money(minorUnits: 200, currency: Currency.cny),
              fee: Money(minorUnits: 100, currency: Currency.cny),
              discount: Money(minorUnits: 50, currency: Currency.cny),
            ),
          ),
        ],
        hasTransaction: false,
      ),
    );
    final container = _container(repaymentAppService: repayment);
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.edit('repayment'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    final review = billRepaymentManualAllocationReviewFromText(
      lines: state.lines,
      manualAllocations: state.manualAllocations,
      principalText: state.principalText,
      interestText: state.interestText,
      feeText: state.feeText,
      discountText: state.discountText,
    );

    expect(state.discountText, '0.50');
    expect(review?.unallocated.discount, Money.zero(Currency.cny));
  });

  test(
    'missing bill allocations remain visible until explicitly removed before saving',
    () async {
      final repayment = _FakeRepaymentAppService(
        editView: credit.BillRepaymentEditView(
          repaymentId: 'repayment',
          billId: 'bill',
          hasTransaction: false,
          allocations: [
            credit.BillRepaymentEditAllocation(
              id: 'linked',
              billItemId: 'bill-item',
              allocated: const credit.RepaymentAmountDto(
                principal: Money(minorUnits: 500, currency: Currency.cny),
                interest: Money(minorUnits: 0, currency: Currency.cny),
                fee: Money(minorUnits: 0, currency: Currency.cny),
                discount: Money(minorUnits: 0, currency: Currency.cny),
              ),
            ),
            credit.BillRepaymentEditAllocation(
              id: 'missing-1',
              billItemId: null,
              allocated: const credit.RepaymentAmountDto(
                principal: Money(minorUnits: 300, currency: Currency.cny),
                interest: Money(minorUnits: 20, currency: Currency.cny),
                fee: Money(minorUnits: 5, currency: Currency.cny),
                discount: Money(minorUnits: 2, currency: Currency.cny),
              ),
            ),
            credit.BillRepaymentEditAllocation(
              id: 'missing-2',
              billItemId: null,
              allocated: const credit.RepaymentAmountDto(
                principal: Money(minorUnits: 200, currency: Currency.cny),
                interest: Money(minorUnits: 30, currency: Currency.cny),
                fee: Money(minorUnits: 5, currency: Currency.cny),
                discount: Money(minorUnits: 3, currency: Currency.cny),
              ),
            ),
          ],
        ),
      );
      final container = _container(repaymentAppService: repayment);
      final provider = billRepaymentFormViewModelProvider(
        const BillRepaymentFormArgs.edit('repayment'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final loaded = await container.read(provider.future);
      final notifier = container.read(provider.notifier);
      expect(loaded.missingAllocations.map((item) => item.id), [
        'missing-1',
        'missing-2',
      ]);
      expect(loaded.principalText, '10.00');
      expect(loaded.interestText, '0.50');
      expect(loaded.feeText, '0.10');
      expect(loaded.discountText, '0.05');
      Future<SubmitOutcome> submit() => notifier.submit(
        principalText: loaded.principalText,
        interestText: loaded.interestText,
        feeText: loaded.feeText,
        discountText: loaded.discountText,
        noteText: '',
      );
      expect(await submit(), isA<SubmitFailure>());
      expect(repayment.editBillCommands, isEmpty);
      notifier.calculateAllocation(
        principalText: '10',
        interestText: '0.50',
        feeText: '0.10',
        discountText: '0.05',
      );
      expect(container.read(provider).value!.missingAllocations, hasLength(2));
      expect(
        container
            .read(provider)
            .value!
            .manualAllocation('bill-item')
            .principal
            .minorUnits,
        500,
      );
      notifier.removeMissingAllocation('missing-1');
      expect(
        container.read(provider).value!.missingAllocations.single.id,
        'missing-2',
      );
      expect(await submit(), isA<SubmitFailure>());
      notifier.removeMissingAllocation('missing-2');
      notifier.setManualAllocationAmount(
        billItemId: 'bill-item',
        principal: const Money(minorUnits: 1000, currency: Currency.cny),
        interest: const Money(minorUnits: 50, currency: Currency.cny),
        fee: const Money(minorUnits: 10, currency: Currency.cny),
        discount: const Money(minorUnits: 5, currency: Currency.cny),
      );
      expect(await submit(), isA<SubmitSuccess>());
      final allocation = repayment.editBillCommands.single.allocations.single;
      expect(allocation.billItemId, 'bill-item');
      expect(allocation.allocated.principal.minorUnits, 1000);
      expect(allocation.allocated.discount.minorUnits, 5);
    },
  );

  test('bill repayment form supports equal allocation mode', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(
      repaymentAppService: repayment,
      billDetail: _billDetailWithTwoConsumptionItems(),
    );
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.create('bill'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    await container.read(provider.future);
    final notifier = container.read(provider.notifier)
      ..setAllocationMode(BillRepaymentAllocationMode.equal);
    notifier.calculateAllocation(
      principalText: '60',
      interestText: '',
      feeText: '',
      discountText: '',
    );
    final outcome = await notifier.submit(
      principalText: '60',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    final allocations = repayment.billRepaymentCommands.single.allocations;
    expect(allocations, hasLength(2));
    expect(allocations[0].billItemId, 'bill-item-1');
    expect(
      allocations[0].allocated.principal,
      const Money(minorUnits: 3000, currency: Currency.cny),
    );
    expect(allocations[1].billItemId, 'bill-item-2');
    expect(
      allocations[1].allocated.principal,
      const Money(minorUnits: 3000, currency: Currency.cny),
    );
  });

  test(
    'bill repayment form allows manual edits after calculated allocation',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(
        repaymentAppService: repayment,
        billDetail: _billDetailWithTwoConsumptionItems(),
      );
      final provider = billRepaymentFormViewModelProvider(
        const BillRepaymentFormArgs.create('bill'),
      );
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      await container.read(provider.future);
      final notifier = container.read(provider.notifier)
        ..setAllocationMode(BillRepaymentAllocationMode.equal);
      notifier.calculateAllocation(
        principalText: '60',
        interestText: '',
        feeText: '',
        discountText: '',
      );
      notifier
        ..setManualAllocationAmount(
          billItemId: 'bill-item-1',
          principal: const Money(minorUnits: 2000, currency: Currency.cny),
        )
        ..setManualAllocationAmount(
          billItemId: 'bill-item-2',
          principal: const Money(minorUnits: 4000, currency: Currency.cny),
        );
      final outcome = await notifier.submit(
        principalText: '60',
        interestText: '',
        feeText: '',
        discountText: '',
        noteText: '',
      );

      expect(outcome, isA<SubmitSuccess>());
      final allocations = repayment.billRepaymentCommands.single.allocations;
      expect(allocations, hasLength(2));
      expect(allocations[0].billItemId, 'bill-item-1');
      expect(
        allocations[0].allocated.principal,
        const Money(minorUnits: 2000, currency: Currency.cny),
      );
      expect(allocations[1].billItemId, 'bill-item-2');
      expect(
        allocations[1].allocated.principal,
        const Money(minorUnits: 4000, currency: Currency.cny),
      );
    },
  );

  test('bill repayment form supports manual allocation mode', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(
      repaymentAppService: repayment,
      billDetail: _billDetailWithTwoConsumptionItems(),
    );
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.create('bill'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    await container.read(provider.future);
    final notifier = container.read(provider.notifier)
      ..setAllocationMode(BillRepaymentAllocationMode.manual)
      ..setManualAllocationAmount(
        billItemId: 'bill-item-1',
        principal: const Money(minorUnits: 2000, currency: Currency.cny),
      )
      ..setManualAllocationAmount(
        billItemId: 'bill-item-2',
        principal: const Money(minorUnits: 4000, currency: Currency.cny),
      );
    final outcome = await notifier.submit(
      principalText: '60',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    final allocations = repayment.billRepaymentCommands.single.allocations;
    expect(allocations, hasLength(2));
    expect(allocations[0].billItemId, 'bill-item-1');
    expect(
      allocations[0].allocated.principal,
      const Money(minorUnits: 2000, currency: Currency.cny),
    );
    expect(allocations[1].billItemId, 'bill-item-2');
    expect(
      allocations[1].allocated.principal,
      const Money(minorUnits: 4000, currency: Currency.cny),
    );
  });

  test('open bill repayment allocates all selected bill items', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(
      repaymentAppService: repayment,
      billDetail: _openBillDetailWithInstallment(),
    );
    final provider = billRepaymentFormViewModelProvider(
      const BillRepaymentFormArgs.create('bill'),
    );
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    final outcome = await container
        .read(provider.notifier)
        .submit(
          principalText: state.principalText,
          interestText: state.interestText,
          feeText: state.feeText,
          discountText: state.discountText,
          noteText: state.noteText,
        );

    expect(state.principalText, '80.00');
    expect(outcome, isA<SubmitSuccess>());
    final command = repayment.billRepaymentCommands.single;
    expect(command.allocations, hasLength(2));
    expect(command.allocations[0].billItemId, 'installment-item');
    expect(
      command.allocations[0].allocated.principal,
      const Money(minorUnits: 5000, currency: Currency.cny),
    );
    expect(command.allocations[1].billItemId, 'consumption-item');
    expect(
      command.allocations[1].allocated.principal,
      const Money(minorUnits: 3000, currency: Currency.cny),
    );
  });

  test('bill conversion installment form submits repayment command', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = billConversionInstallmentFormViewModelProvider('bill');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    final loaded = state as BillConversionInstallmentLoaded;
    final outcome = await container
        .read(provider.notifier)
        .submit(principalText: loaded.principalText, noteText: '');

    expect(state, isA<BillConversionInstallmentLoaded>());
    expect(outcome, isA<UiActionSuccess<String>>());
    final command = repayment.billConversionCommands.single;
    expect(command.billId, 'bill');
    expect(command.stageTerms.totalPeriods, 12);
    expect(
      command.stageTerms.repayments.single.method,
      credit.InstallmentRepaymentMethod.equalInstallment,
    );
    expect(command.allocations, hasLength(1));
    expect(command.allocations.single.billItemId, 'bill-item');
    expect(
      command.allocations.single.allocated.principal,
      const Money(minorUnits: 6000, currency: Currency.cny),
    );
  });

  test(
    'bill conversion applies the shared installment configuration',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(repaymentAppService: repayment);
      final provider = billConversionInstallmentFormViewModelProvider('bill');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);

      await container.read(provider.future);
      container
          .read(provider.notifier)
          .applyConfiguration(
            InstallmentConfigurationDraft(
              currency: Currency.cny,
              principal: const Money(minorUnits: 5000, currency: Currency.cny),
              borrowingDate: DateTime(2026, 9, 10),
              terms: InstallmentTermsDraft.loan(DateTime(2026, 9, 10)),
              productId: 'product-1',
              productName: '等额本金',
            ),
          );

      final state =
          await container.read(provider.future)
              as BillConversionInstallmentLoaded;
      final outcome = await container
          .read(provider.notifier)
          .submit(principalText: state.principalText, noteText: '');

      expect(outcome, isA<UiActionSuccess<String>>());
      final command = repayment.billConversionCommands.single;
      expect(command.borrowingDate, DateTime(2026, 9, 10));
      expect(command.stageTerms.firstDate, DateTime(2026, 10, 10));
    },
  );

  test('unattributed repayment form submits account repayment', () async {
    final repayment = _FakeRepaymentAppService();
    final container = _container(repaymentAppService: repayment);
    final provider = unattributedRepaymentFormViewModelProvider('loan');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);

    final state = await container.read(provider.future);
    final notifier = container.read(provider.notifier);
    final outcome = await notifier.submit(
      principalText: state.principalText,
      interestText: '1',
      feeText: '2',
      discountText: '0.50',
      noteText: '',
    );

    expect(state.principalText, '25.00');
    expect(outcome, isA<SubmitSuccess>());
    final command = repayment.unattributedCommands.single;
    expect(command.accountId, 'loan');
    expect(
      command.amount.principal,
      const Money(minorUnits: 2500, currency: Currency.cny),
    );
    expect(
      command.amount.interest,
      const Money(minorUnits: 100, currency: Currency.cny),
    );
    expect(
      command.amount.fee,
      const Money(minorUnits: 200, currency: Currency.cny),
    );
    expect(
      command.amount.discount,
      const Money(minorUnits: 50, currency: Currency.cny),
    );
    expect(command.transactionInfo.paidFromAccountId, 'cash');
  });

  test(
    'unattributed repayment uses liability currency and booking rate',
    () async {
      final repayment = _FakeRepaymentAppService();
      final container = _container(
        repaymentAppService: repayment,
        accountCurrency: Currency.usd,
        sourceCurrency: Currency.usd,
        creditOverview: _creditOverview(currency: Currency.usd),
      );
      final provider = unattributedRepaymentFormViewModelProvider('loan');
      final subscription = container.listen(provider, (_, _) {});
      addTearDown(subscription.close);
      final state = await container.read(provider.future);

      container
          .read(
            container.read(provider.notifier).bookingRatesFor(state).notifier,
          )
          .confirm(Rational.fromInt(7));

      final outcome = await container
          .read(provider.notifier)
          .submit(
            principalText: '10.00',
            interestText: '1.25',
            feeText: '',
            discountText: '',
            noteText: '',
          );

      expect(state.currency, Currency.usd);
      expect(outcome, isA<SubmitSuccess>());
      final command = repayment.unattributedCommands.single;
      expect(
        command.amount.principal,
        const Money(minorUnits: 1000, currency: Currency.usd),
      );
      expect(
        command.transactionInfo.bookingRates.rates[Currency.usd],
        Rational.fromInt(7),
      );
    },
  );

  test('refund form submits refund command', () async {
    final posting = _FakeAdvanceOrchestrationService();
    final container = _container(advanceOrchestration: posting);
    final provider = refundFormViewModelProvider('parent');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final viewModel = container.read(provider.notifier)
      ..setRefundToAccountId('cash');

    final outcome = await viewModel.submit(amountText: '5', noteText: '');

    expect(outcome, isA<SubmitSuccess>());
    expect(posting.refundCommands.single.parentTransactionId, 'parent');
    expect(
      posting.refundCommands.single.amount,
      const Money(minorUnits: 500, currency: Currency.cny),
    );
  });

  test('advance close form submits close command', () async {
    final posting = _FakeAdvanceOrchestrationService();
    final container = _container(advanceOrchestration: posting);
    final provider = advanceSettlementFormViewModelProvider('parent');
    final subscription = container.listen(provider, (_, _) {});
    addTearDown(subscription.close);
    await container.read(provider.future);
    final viewModel = container.read(provider.notifier)
      ..setReceiveAccountId('cash');

    final outcome = await viewModel.submit(
      bookingRates: testBookingRates(),
      amountText: '8',
      noteText: '',
    );

    expect(outcome, isA<SubmitSuccess>());
    expect(posting.closeCommands.single.advanceTransactionId, 'parent');
    expect(
      posting.closeCommands.single.actualReceivedAmount,
      const Money(minorUnits: 800, currency: Currency.cny),
    );
  });
}

ProviderContainer _container({
  Stream<List<TagView>>? tags,
  Currency accountCurrency = Currency.cny,
  Currency sourceCurrency = Currency.cny,
  _FakeInstallmentContractAppService? installmentAppService,
  _FakeRepaymentAppService? repaymentAppService,
  _FakeAdvanceOrchestrationService? advanceOrchestration,
  credit_query.BillDetailReadModel? billDetail,
  credit_query.CreditAccountOverviewReadModel? creditOverview,
  TransactionReadModel? transactionDetail,
  Set<String> editTagIds = const {},
}) {
  final accounts = [
    _account('cash', AccountType.asset, currency: sourceCurrency),
    _account(
      'payable',
      AccountType.liability,
      profileKey: AccountProfileKind.payable.key,
      currency: accountCurrency,
    ),
    _account(
      'loan',
      AccountType.liability,
      profileKey: AccountProfileKind.loan.key,
      currency: accountCurrency,
    ),
    _account(
      'card',
      AccountType.liability,
      profileKey: AccountProfileKind.credit.key,
      currency: accountCurrency,
    ),
    _account('company', AccountType.asset, currency: sourceCurrency),
  ];
  final repaymentServices = repaymentAppService ?? _FakeRepaymentAppService();
  final container = ProviderContainer(
    overrides: [
      testLedgerConfigurationOverride(),
      bookingQuotesProvider.overrideWith(
        (ref) => Stream.value((checkedAt: null, quotes: const {})),
      ),
      bookSelectionTestOverride,
      bookListTestOverride,
      accountsForSelectionPurposeProvider.overrideWith(
        (ref, purpose) => Stream.value(switch (purpose) {
          AccountSelectionPurpose.repaymentTarget => [
            accounts[1],
            accounts[2],
            accounts[3],
          ],
          AccountSelectionPurpose.repaymentSource =>
            accounts
                .where((account) => account.type == AccountType.asset)
                .toList(),
          AccountSelectionPurpose.settlement => [accounts[0]],
          _ => const <Account>[],
        }),
      ),
      accountsByIdProvider.overrideWith(
        (ref) =>
            Stream.value({for (final account in accounts) account.id: account}),
      ),
      if (tags == null)
        tagListProvider.overrideWithValue(const AsyncData(<TagView>[]))
      else
        tagListProvider.overrideWith((ref) => tags),
      transactionTagIdsProvider.overrideWith(
        (ref, id) => Stream.value(editTagIds),
      ),
      transactionDetailProvider.overrideWith(
        (ref, id) => Stream.value(transactionDetail ?? _detail()),
      ),
      billDetailProvider.overrideWith(
        (ref, id) async => billDetail ?? _billDetail(),
      ),
      creditAccountOverviewProvider.overrideWith(
        (ref, id) async => creditOverview ?? _creditOverview(),
      ),
      installmentProvider.overrideWith((ref, id) async => _contract()),
      installmentDetailProvider.overrideWith(
        (ref, id) async => credit_query.InstallmentDetailDTO(
          installment: _contract(),
          schedules: [_schedule()],
        ),
      ),
      installmentRepricingProvider.overrideWith((ref, id) async => null),
      installmentInterestAdjustmentProvider.overrideWith(
        (ref, id) async => null,
      ),
      installmentActivitiesProvider.overrideWith((ref, id) async => const []),
      installmentsByAccountProvider.overrideWith((ref, id) async => const []),
      installmentContractAppServiceProvider.overrideWithValue(
        installmentAppService ?? _FakeInstallmentContractAppService(),
      ),
      billRepaymentAppServiceProvider.overrideWithValue(
        repaymentServices.bills,
      ),
      installmentPrepaymentAppServiceProvider.overrideWithValue(
        repaymentServices.prepayments,
      ),
      accountRepaymentAppServiceProvider.overrideWithValue(
        repaymentServices.accounts,
      ),
      transactionPostingAppServiceProvider.overrideWithValue(
        repaymentServices.posting,
      ),
      transactionEditAppServiceProvider.overrideWithValue(
        repaymentServices.editing,
      ),
      advanceOrchestrationAppServiceProvider.overrideWithValue(
        advanceOrchestration ?? _FakeAdvanceOrchestrationService(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

class _FakeInstallmentContractAppService
    implements credit.InstallmentContractAppService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeRepaymentAppService {
  _FakeRepaymentAppService({this.exception, this.editException, this.editView});

  final Object? exception;
  final Object? editException;
  final credit.BillRepaymentEditView? editView;
  final _repaymentCommands = <CreateRepaymentCommand>[];
  final _editRepaymentCommands = <EditRepaymentCommand>[];
  final prepaymentCommands =
      <credit.CreateContractPrepaymentRepaymentCommand>[];
  final billRepaymentCommands = <credit.CreateBillRepaymentCommand>[];
  final editBillCommands = <credit.EditBillRepaymentCommand>[];
  final billConversionCommands =
      <credit.CreateBillConversionInstallmentRepaymentCommand>[];
  final unattributedCommands = <credit.CreateUnattributedRepaymentCommand>[];
  final deleteCommands = <credit.DeleteCreditRepaymentCommand>[];

  late final credit.BillRepaymentAppService bills =
      _FakeBillRepaymentAppService(this);
  late final credit.InstallmentPrepaymentAppService prepayments =
      _FakeInstallmentPrepaymentAppService(this);
  late final credit.AccountRepaymentAppService accounts =
      _FakeAccountRepaymentAppService(this);
  late final _FakePostingService posting = _FakePostingService(this);
  late final _FakeEditService editing = _FakeEditService(this);
}

class _FakeBillRepaymentAppService implements credit.BillRepaymentAppService {
  const _FakeBillRepaymentAppService(this._test);

  final _FakeRepaymentAppService _test;

  @override
  Future<credit.CreateRepaymentResult> createBillRepayment(
    credit.CreateBillRepaymentCommand command,
  ) async {
    _test.billRepaymentCommands.add(command);
    return const credit.CreateRepaymentResult(
      repaymentId: 'repayment',
      transactionId: 'transaction',
    );
  }

  @override
  Future<credit.BillRepaymentEditView?> loadBillRepaymentEditView(
    String repaymentId,
  ) async => _test.editView;

  @override
  Future<credit.CreateRepaymentResult> editBillRepayment(
    credit.EditBillRepaymentCommand command,
  ) async {
    _test.editBillCommands.add(command);
    return credit.CreateRepaymentResult(repaymentId: command.repaymentId);
  }

  @override
  Future<credit.CreateRepaymentResult> createBillConversionInstallmentRepayment(
    credit.CreateBillConversionInstallmentRepaymentCommand command,
  ) async {
    _test.billConversionCommands.add(command);
    return const credit.CreateRepaymentResult(
      repaymentId: 'repayment',
      contractId: 'contract',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeInstallmentPrepaymentAppService
    implements credit.InstallmentPrepaymentAppService {
  const _FakeInstallmentPrepaymentAppService(this._test);

  final _FakeRepaymentAppService _test;

  @override
  Future<credit.CreateRepaymentResult> createContractPrepaymentRepayment(
    credit.CreateContractPrepaymentRepaymentCommand command,
  ) async {
    _test.prepaymentCommands.add(command);
    return const credit.CreateRepaymentResult(
      repaymentId: 'repayment',
      transactionId: 'transaction',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountRepaymentAppService
    implements credit.AccountRepaymentAppService {
  const _FakeAccountRepaymentAppService(this._test);

  final _FakeRepaymentAppService _test;

  @override
  Future<credit.CreateRepaymentResult> createAccountRepayment(
    credit.CreateUnattributedRepaymentCommand command,
  ) async {
    _test.unattributedCommands.add(command);
    return const credit.CreateRepaymentResult(
      repaymentId: 'repayment',
      transactionId: 'transaction',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakePostingService implements TransactionPostingAppService {
  const _FakePostingService(this._test);

  final _FakeRepaymentAppService _test;
  List<CreateRepaymentCommand> get repaymentCommands =>
      _test._repaymentCommands;

  @override
  Future<PostedTransactionResult> createRepayment(
    CreateRepaymentCommand command,
  ) async {
    _test._repaymentCommands.add(command);
    final exception = _test.exception;
    if (exception != null) throw exception;
    return const PostedTransactionResult(transactionId: 'transaction');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeEditService implements TransactionEditAppService {
  const _FakeEditService(this._test);

  final _FakeRepaymentAppService _test;
  List<EditRepaymentCommand> get repaymentCommands =>
      _test._editRepaymentCommands;

  @override
  Future<PostedTransactionResult> editRepayment(
    EditRepaymentCommand command,
  ) async {
    _test._editRepaymentCommands.add(command);
    final exception = _test.editException;
    if (exception != null) throw exception;
    return const PostedTransactionResult(
      transactionId: 'repayment-transaction',
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdvanceOrchestrationService
    implements AdvanceOrchestrationAppService {
  final refundCommands = <CreateAdvanceRefundWorkflowCommand>[];
  final closeCommands = <CreateAdvanceSettlementWorkflowCommand>[];

  @override
  Future<String> createRefund(
    CreateAdvanceRefundWorkflowCommand command,
  ) async {
    refundCommands.add(command);
    return 'transaction';
  }

  @override
  Future<String> createSettlement(
    CreateAdvanceSettlementWorkflowCommand command,
  ) async {
    closeCommands.add(command);
    return 'transaction';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Account _account(
  String id,
  AccountType type, {
  String? profileKey,
  Currency currency = Currency.cny,
}) {
  return Account(
    id: id,
    name: id,
    type: type,
    subtype: switch (type) {
      AccountType.asset => AccountSubtype.fund,
      AccountType.liability =>
        profileKey == AccountProfileKind.loan.key
            ? AccountSubtype.loan
            : AccountSubtype.payable,
      _ => null,
    },
    profileKey: profileKey,
    balance: Money.zero(currency),
  );
}

TransactionReadModel _repaymentDetail({String liabilityAccountId = 'payable'}) {
  return TransactionReadModel(
    bookingRates: testBookingRates(),
    id: 'repayment-transaction',
    businessPurpose: BusinessPurpose.debtRepayment,
    occurredAt: DateTime(2026, 10, 20, 9),
    primaryAmount: const Money(minorUnits: 5200, currency: Currency.cny),
    note: '原备注',
    isExcludedFromStats: false,
    isExcludedFromBudget: false,
    lines: [
      TransactionLine(
        id: 'repayment-liability',
        transactionId: 'repayment-transaction',
        lineNo: 1,
        role: TransactionRole.liability,
        accountId: liabilityAccountId,
        amount: const Money(minorUnits: 5000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'repayment-interest',
        transactionId: 'repayment-transaction',
        lineNo: 2,
        role: TransactionRole.interest,
        amount: const Money(minorUnits: 200, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'repayment-settlement',
        transactionId: 'repayment-transaction',
        lineNo: 3,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: const Money(minorUnits: 5200, currency: Currency.cny),
      ),
    ],
  );
}

credit_query.InstallmentDTO _contract() {
  final now = DateTime(2026);
  return credit_query.InstallmentDTO(
    id: 'contract',
    name: '家庭贷款',
    liabilityAccountId: 'loan',
    disbursementAccountId: 'cash',
    installmentType: credit.InstallmentType.disbursement,
    principal: const Money(minorUnits: 10000, currency: Currency.cny),
    borrowingDate: now,
    status: credit.InstallmentContractStatus.active,
    createdAt: now,
    repaymentProgress: const credit_query.InstallmentRepaymentProgressDTO(
      completedPeriodCount: 0,
      totalPeriodCount: 10,
      remainingPrincipal: Money(minorUnits: 10000, currency: Currency.cny),
      repaid: credit.RepaymentAmountBreakdown(
        principal: Money(minorUnits: 0, currency: Currency.cny),
        interest: Money(minorUnits: 0, currency: Currency.cny),
        fee: Money(minorUnits: 0, currency: Currency.cny),
        discount: Money(minorUnits: 0, currency: Currency.cny),
      ),
    ),
    stageTerms: InstallmentContractTerms.singleStage(
      id: 'contract:stage:1',
      totalPeriods: 10,
      firstDate: now,
      lastDate: now,
      method: credit.InstallmentRepaymentMethod.equalPrincipal,
      accrual: credit.InterestAccrualMethod.monthly,
      feeMinor: 0,
      currency: Currency.cny,
    ),
  );
}

credit_query.InstallmentScheduleDTO _schedule() {
  final now = DateTime(2026);
  return credit_query.InstallmentScheduleDTO(
    id: 'schedule',
    contractId: 'contract',
    periodNo: 1,
    expectedRepaymentDate: now,
    expectedPrincipal: const Money(minorUnits: 1000, currency: Currency.cny),
    expectedInterest: const Money(minorUnits: 100, currency: Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    status: credit.InstallmentScheduleStatus.pending,
    createdAt: now,
  );
}

credit_query.BillDetailReadModel _billDetail({
  Currency currency = Currency.cny,
}) {
  final period = credit_query.BillPeriod(year: 2026, month: 6);
  final allocated = credit_query.RepaymentAmountDto(
    principal: Money(minorUnits: 4000, currency: currency),
    interest: Money(minorUnits: 100, currency: currency),
    fee: Money.zero(currency),
    discount: Money.zero(currency),
  );
  return credit_query.BillDetailReadModel(
    summary: credit_query.BillSummaryReadModel(
      id: 'bill',
      accountId: 'loan',
      period: period,
      status: credit_query.BillStatus.billed,
      expectedPrincipal: Money(minorUnits: 10000, currency: currency),
      expectedInterest: Money(minorUnits: 300, currency: currency),
      expectedFee: Money(minorUnits: 100, currency: currency),
      pendingPrincipal: Money(minorUnits: 6000, currency: currency),
      itemCount: 1,
      overdueItemCount: 0,
      windowRepaymentDate: DateTime(2026, 6, 20),
    ),
    items: [
      credit_query.BillItemReadModel(
        id: 'bill-item',
        itemType: credit_query.BillItemType.consumption,
        status: credit_query.BillItemStatus.pending,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: Money(minorUnits: 10000, currency: currency),
        expectedInterest: Money(minorUnits: 300, currency: currency),
        expectedFee: Money(minorUnits: 100, currency: currency),
        allocated: allocated,
        isOverdue: false,
      ),
    ],
    repayments: const [],
  );
}

credit_query.BillDetailReadModel _settledInterestOnlyBillDetail() {
  final period = credit_query.BillPeriod(year: 2026, month: 6);
  return credit_query.BillDetailReadModel(
    summary: credit_query.BillSummaryReadModel(
      id: 'bill',
      accountId: 'loan',
      period: period,
      status: credit_query.BillStatus.settled,
      expectedPrincipal: Money.zero(Currency.cny),
      expectedInterest: const Money(minorUnits: 2000, currency: Currency.cny),
      expectedFee: Money.zero(Currency.cny),
      pendingPrincipal: Money.zero(Currency.cny),
      itemCount: 1,
      overdueItemCount: 0,
    ),
    items: [
      credit_query.BillItemReadModel(
        id: 'bill-item',
        itemType: credit_query.BillItemType.consumption,
        status: credit_query.BillItemStatus.paid,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: Money.zero(Currency.cny),
        expectedInterest: const Money(minorUnits: 2000, currency: Currency.cny),
        expectedFee: Money.zero(Currency.cny),
        allocated: const credit_query.RepaymentAmountDto(
          principal: Money(minorUnits: 0, currency: Currency.cny),
          interest: Money(minorUnits: 1000, currency: Currency.cny),
          fee: Money(minorUnits: 0, currency: Currency.cny),
          discount: Money(minorUnits: 0, currency: Currency.cny),
        ),
        isOverdue: false,
      ),
    ],
    repayments: const [],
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

credit_query.BillDetailReadModel _openBillDetailWithInstallment() {
  final period = credit_query.BillPeriod(year: 2026, month: 6);
  final summary = credit_query.BillSummaryReadModel(
    id: 'bill',
    accountId: 'loan',
    period: period,
    status: credit_query.BillStatus.open,
    expectedPrincipal: const Money(minorUnits: 8000, currency: Currency.cny),
    expectedInterest: Money.zero(Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    pendingPrincipal: const Money(minorUnits: 8000, currency: Currency.cny),
    itemCount: 2,
    overdueItemCount: 0,
  );
  return credit_query.BillDetailReadModel(
    summary: summary,
    items: [
      credit_query.BillItemReadModel(
        id: 'installment-item',
        itemType: credit_query.BillItemType.installment,
        accountKind: credit_query.CreditLiabilityAccountKind.credit,
        installmentType: credit_query.InstallmentType.disbursement,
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
        id: 'consumption-item',
        itemType: credit_query.BillItemType.consumption,
        status: credit_query.BillItemStatus.pending,
        repaymentDate: DateTime(2026, 6, 20),
        expectedPrincipal: const Money(
          minorUnits: 3000,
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

credit_query.CreditAccountOverviewReadModel _creditOverview({
  Currency currency = Currency.cny,
}) {
  return credit_query.CreditAccountOverviewReadModel(
    creditAccount: credit_query.CreditLiabilityAccountReadModel(
      id: 'credit-extension',
      accountId: 'loan',
      kind: credit_query.CreditLiabilityAccountKind.credit,
      billingDayToNext: true,
      creditLimit: Money(minorUnits: 100000, currency: currency),
      billingDay: 5,
      repaymentDay: 25,
    ),
    liabilityBalance: Money(minorUnits: 2500, currency: currency),
    availableCredit: Money(minorUnits: 97500, currency: currency),
    buckets: credit_query.CreditDebtBucketsReadModel(
      billDebt: Money.zero(currency),
      futureContractDebt: Money.zero(currency),
      unattributedDebt: Money(minorUnits: 2500, currency: currency),
    ),
  );
}

TransactionReadModel _detail() {
  final transaction = Transaction(
    bookingRates: testBookingRates(),
    id: 'parent',
    businessPurpose: BusinessPurpose.advance,
    occurredAt: DateTime(2026),
    primaryAmount: const Money(minorUnits: 1000, currency: Currency.cny),
    sourceKind: SourceKind.manual,
    isExcludedFromStats: false,
    isExcludedFromBudget: false,
    lines: const [
      TransactionLine(
        id: 'advance-category',
        transactionId: 'parent',
        lineNo: 1,
        role: TransactionRole.advanceExpenseCategory,
        accountId: 'expense',
        amount: Money(minorUnits: 1000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'advance-out',
        transactionId: 'parent',
        lineNo: 2,
        role: TransactionRole.settlementOut,
        accountId: 'cash',
        amount: Money(minorUnits: 1000, currency: Currency.cny),
      ),
      TransactionLine(
        id: 'advance-receivable',
        transactionId: 'parent',
        lineNo: 3,
        role: TransactionRole.receivable,
        accountId: 'company',
        amount: Money(minorUnits: 1000, currency: Currency.cny),
      ),
    ],
    entries: [
      Entry(
        id: 'entry-1',
        transactionId: 'parent',
        accountId: 'company',
        direction: EntryDirection.debit,
        amount: const Money(minorUnits: 1000, currency: Currency.cny),
      ),
      Entry(
        id: 'entry-2',
        transactionId: 'parent',
        accountId: 'cash',
        direction: EntryDirection.credit,
        amount: const Money(minorUnits: 1000, currency: Currency.cny),
      ),
    ],
  );
  return TransactionReadModel.fromTransaction(
    transaction: transaction,
    createdAt: DateTime(2026),
    lines: transaction.lines,
    refundSummary: const RefundSummary(
      refundedTotal: Money(minorUnits: 200, currency: Currency.cny),
      originalCategoryAllocations: [
        AccountAmountAllocation(
          accountId: 'expense',
          amount: Money(minorUnits: 1000, currency: Currency.cny),
        ),
      ],
      refundedCategoryAllocations: [
        AccountAmountAllocation(
          accountId: 'expense',
          amount: Money(minorUnits: 200, currency: Currency.cny),
        ),
      ],
    ),
    advanceSummary: const AdvanceSummary(
      advanceAmount: Money(minorUnits: 1000, currency: Currency.cny),
      refundedAmount: Money(minorUnits: 200, currency: Currency.cny),
      receivedAmount: Money(minorUnits: 0, currency: Currency.cny),
      outstanding: Money(minorUnits: 800, currency: Currency.cny),
      isClosed: false,
      advanceRefundedAmount: Money(minorUnits: 0, currency: Currency.cny),
      gapAmount: Money(minorUnits: 0, currency: Currency.cny),
    ),
    children: [
      TransactionReadModel(
        bookingRates: testBookingRates(),
        id: 'refund',
        parentTransactionId: 'parent',
        businessPurpose: BusinessPurpose.refund,
        occurredAt: DateTime(2026),
        primaryAmount: const Money(minorUnits: 200, currency: Currency.cny),
        isExcludedFromStats: false,
        isExcludedFromBudget: false,
      ),
    ],
  );
}
