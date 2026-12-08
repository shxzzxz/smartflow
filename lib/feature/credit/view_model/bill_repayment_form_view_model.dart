import 'package:smartflow/feature/shared/view_model/input_currency.dart';
import '../../shared/provider/book_providers.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/provider.dart';
import '../../../application/credit/credit_command_api.dart' as credit;
import '../../../application/credit/credit_query_api.dart' as credit_query;
import '../../../application/ledger/ledger_query_api.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/text/text_normalizer.dart';
import '../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../shared/account_profile/account_selection_purpose.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../provider/bill_query_providers.dart';
import '../provider/installment_query_providers.dart';
import '../provider/credit_account_query_providers.dart';
import '../presentation/bill_item_presentation.dart';
import '../presentation/bill_repayment_allocation.dart';
import '../presentation/bill_repayment_presentation.dart';
import 'bill_repayment_command_mapping.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

part 'bill_repayment_form_view_model.g.dart';

final _logger = Logger('feature.credit.bill_repayment_form');

@riverpod
class BillRepaymentFormViewModel extends _$BillRepaymentFormViewModel {
  BookingRateViewModelProvider _ratesFor(
    Currency currency,
    BookingRates? historicalRates,
  ) => bookingRateViewModelProvider(
    scope: ('bill-repayment', args),
    currency: currency,
    historicalRates: historicalRates,
  );

  BookingRateViewModelProvider get bookingRateProvider => _ratesFor(
    state.requireValue.currency,
    state.requireValue.historicalRates,
  );

  @override
  Future<BillRepaymentFormState> build(BillRepaymentFormArgs args) async {
    final editView = args.repaymentId == null
        ? null
        : await ref
              .read(billRepaymentAppServiceProvider)
              .loadBillRepaymentEditView(args.repaymentId!);
    final billId = args.billId ?? editView?.billId;
    final repaymentSourceAccounts = await ref.watch(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ).future,
    );

    if (billId == null || (args.repaymentId != null && editView == null)) {
      return BillRepaymentFormState.notFound(
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }
    final detail = await ref.watch(billDetailProvider(billId).future);
    if (detail == null) {
      return BillRepaymentFormState.notFound(
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }

    final transactionId = editView?.transactionId;
    final historicalRates = transactionId == null
        ? null
        : (await ref.watch(
            transactionDetailProvider(transactionId).future,
          ))!.bookingRates;
    ref.watch(
      _ratesFor(
        detail.summary.expectedPrincipal.currency,
        historicalRates,
      ).notifier,
    );
    final lines = _allocationLines(detail, editing: editView?.allocations);
    final missingAllocations = [
      for (final allocation
          in editView?.allocations ??
              const <credit.BillRepaymentEditAllocation>[])
        if (allocation.billItemId == null) allocation,
    ];
    if (lines.isEmpty && missingAllocations.isEmpty) {
      return BillRepaymentFormState.noPending(
        summary: detail.summary,
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }

    final pending = editView == null
        ? _pendingBreakdown(lines, detail.summary.expectedPrincipal.currency)
        : _totalAllocations(
            editView.allocations,
            detail.summary.expectedPrincipal.currency,
          );
    final repaymentAccounts = _repaymentAccounts(
      repaymentSourceAccounts,
      detail.summary.accountId,
      detail.summary.expectedPrincipal.currency,
    );
    final defaultManualAllocations = editView == null
        ? _manualAmountsFromDrafts(
            _allocationReview(
              lines: lines,
              mode: BillRepaymentAllocationMode.fifo,
              amount: pending,
            ).allocations,
          )
        : _manualAmountsFromEditAllocations(editView.allocations);
    return BillRepaymentFormState.loaded(
      summary: detail.summary,
      lines: lines,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: pending.principal.format(),
      interestText: _optionalDefaultText(pending.interest),
      feeText: _optionalDefaultText(pending.fee),
      discountText: _optionalDefaultText(pending.discount),
      paidFromAccountId: _selectedId(
        editView?.paidFromAccountId,
        repaymentAccounts,
      ),
      occurredAt: editView?.occurredAt ?? DateTime.now(),
      noteText: editView?.note ?? '',
      createTransaction: editView?.hasTransaction ?? true,
      historicalRates: historicalRates,
      editingRepaymentId: editView?.repaymentId,
      manualAllocations: defaultManualAllocations,
      missingAllocations: missingAllocations,
    );
  }

  void setOccurredAt(DateTime value) =>
      _update((state) => state.copyWith(occurredAt: value));

  void setPaidFromAccountId(String? value) =>
      _update((state) => state.copyWith(paidFromAccountId: value));

  void setCreateTransaction(bool value) =>
      _update((state) => state.copyWith(createTransaction: value));

  void setAllocationMode(BillRepaymentAllocationMode value) =>
      _update((state) => state.copyWith(allocationMode: value));

  void removeMissingAllocation(String id) => _update(
    (state) => state.copyWith(
      missingAllocations: [
        for (final allocation in state.missingAllocations)
          if (allocation.id != id) allocation,
      ],
    ),
  );

  void calculateAllocation({
    required String principalText,
    required String interestText,
    required String feeText,
    required String discountText,
  }) => _update((state) {
    if (state.allocationMode == BillRepaymentAllocationMode.manual ||
        state.missingAllocations.isNotEmpty) {
      return state;
    }
    final amount = _amountFromText(
      principalText: principalText,
      interestText: interestText,
      feeText: feeText,
      discountText: discountText,
      currency: state.currency,
    );
    if (amount == null) return state;
    final review = _allocationReview(
      lines: state.lines,
      mode: state.allocationMode,
      amount: amount,
    );
    return state.copyWith(
      manualAllocations: _manualAmountsFromDrafts(review.allocations),
    );
  });

  void setManualAllocationAmount({
    required String billItemId,
    Money? principal,
    Money? interest,
    Money? fee,
    Money? discount,
  }) {
    _update((state) {
      final current =
          state.manualAllocations[billItemId] ??
          credit.RepaymentAmountBreakdown.zeroFor(state.currency);
      return state.copyWith(
        manualAllocations: {
          ...state.manualAllocations,
          billItemId: credit.RepaymentAmountBreakdown(
            principal: principal ?? current.principal,
            interest: interest ?? current.interest,
            fee: fee ?? current.fee,
            discount: discount ?? current.discount,
          ),
        },
      );
    });
  }

  Future<SubmitOutcome> submit({
    required String principalText,
    required String interestText,
    required String feeText,
    required String discountText,
    required String noteText,
  }) async {
    final current = state.asData?.value;
    if (current == null || !current.isLoaded) {
      return _invalidCommand('账单还款表单尚未加载');
    }
    if (current.missingAllocations.isNotEmpty) {
      return _invalidCommand('存在无明细分项，请先移除并纠正还款分摊');
    }
    final currency = current.currency;
    final bookingRates = ref.read(bookingRateProvider).bookingRates;
    final principal = _parseOptionalNonNegativeMoney(principalText, currency);
    if (principal == null) return _invalidCommand('请输入有效本金');
    final interest = _parseOptionalNonNegativeMoney(interestText, currency);
    if (interest == null) return _invalidCommand('请输入有效利息');
    final fee = _parseOptionalNonNegativeMoney(feeText, currency);
    if (fee == null) return _invalidCommand('请输入有效手续费');
    final discount = _parseOptionalNonNegativeMoney(discountText, currency);
    if (discount == null) return _invalidCommand('请输入有效优惠');
    final cashPaid = principal + interest + fee - discount;
    if (cashPaid.minorUnits <= 0) {
      return _invalidCommand('实付金额必须大于 0');
    }
    final paidFromAccountId = current.createTransaction
        ? _selectedId(current.paidFromAccountId, current.repaymentAccounts)
        : null;
    if (current.createTransaction && paidFromAccountId == null) {
      return _invalidCommand('请选择还款账户');
    }
    if (current.createTransaction && bookingRates == null) {
      return _invalidCommand('请补充 ${currency.code} 入账汇率');
    }

    final amount = credit.RepaymentAmountBreakdown(
      principal: principal,
      interest: interest,
      fee: fee,
      discount: discount,
    );
    final review = billRepaymentManualAllocationReview(
      lines: current.lines,
      manualAllocations: current.manualAllocations,
      amount: amount,
    );
    if (review.allocations.isEmpty ||
        review.totalAllocated.cashPaid.minorUnits <= 0) {
      return _invalidCommand('账单没有可还明细');
    }
    if (_hasNonZeroPart(review.unallocated)) {
      return _invalidCommand('分摊合计必须等于还款金额');
    }
    final commandAllocations = billRepaymentCommandAllocations(
      review.allocations,
    );

    _update((state) => state.copyWith(submitting: true));
    try {
      return await guardSubmit(_logger, 'Bill repayment form submit', () async {
        final service = ref.read(billRepaymentAppServiceProvider);
        if (current.editingRepaymentId == null) {
          await service.createBillRepayment(
            credit.CreateBillRepaymentCommand(
              billId: current.summary!.id,
              allocations: commandAllocations,
              transactionInfo: paidFromAccountId == null
                  ? null
                  : credit.RepaymentTransactionInfo(
                      bookId:
                          (await ref
                                  .read(bookSelectionViewModelProvider.notifier)
                                  .snapshot())
                              .currentBook
                              .id,
                      bookingRates: bookingRates!,
                      paidFromAccountId: paidFromAccountId,
                      occurredAt: current.occurredAt,
                    ),
              repaymentDate: paidFromAccountId == null
                  ? current.occurredAt
                  : null,
              note: trimToNull(noteText),
            ),
          );
        } else {
          await service.editBillRepayment(
            credit.EditBillRepaymentCommand(
              repaymentId: current.editingRepaymentId!,
              allocations: commandAllocations,
              transactionInfo: paidFromAccountId == null
                  ? null
                  : credit.RepaymentTransactionInfo(
                      bookingRates: bookingRates!,
                      bookId:
                          (await ref
                                  .read(bookSelectionViewModelProvider.notifier)
                                  .snapshot())
                              .currentBook
                              .id,
                      paidFromAccountId: paidFromAccountId,
                      occurredAt: current.occurredAt,
                      note: trimToNull(noteText),
                    ),
              repaymentDate: paidFromAccountId == null
                  ? current.occurredAt
                  : null,
              note: trimToNull(noteText),
            ),
          );
        }
        _invalidateAfterSubmit(accountId: current.summary!.accountId);
      });
    } finally {
      _update((state) => state.copyWith(submitting: false));
    }
  }

  void _invalidateAfterSubmit({required String accountId}) {
    ref.invalidate(billDetailProvider(state.requireValue.summary!.id));
    ref.invalidate(billSummariesByAccountProvider(accountId));
    ref.invalidate(accountBillPreviewProvider(accountId));
    ref.invalidate(accountsByIdProvider);
    ref.invalidate(transactionFeedProvider(settlementAccountId: accountId));
    ref.invalidate(installmentsByAccountProvider(accountId));
    ref.invalidate(creditAccountOverviewProvider(accountId));
    ref.invalidate(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ),
    );
  }

  void _update(BillRepaymentFormState Function(BillRepaymentFormState) update) {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncData(update(current));
  }

  SubmitOutcome _invalidCommand(String message) {
    return SubmitOutcome.failure(
      UiError(
        code: LedgerErrorCode.transactionInvalidCommand.code,
        message: message,
      ),
    );
  }
}

enum BillRepaymentFormLoadStatus { loaded, notFound, noPending }

class BillRepaymentFormState {
  const BillRepaymentFormState({
    required this.status,
    required this.repaymentSourceAccounts,
    required this.lines,
    required this.principalText,
    required this.interestText,
    required this.feeText,
    required this.discountText,
    required this.noteText,
    required this.occurredAt,
    required this.createTransaction,
    required this.allocationMode,
    required this.manualAllocations,
    required this.submitting,
    this.summary,
    this.paidFromAccountId,
    this.editingRepaymentId,
    this.historicalRates,
    this.missingAllocations = const [],
  });

  factory BillRepaymentFormState.loaded({
    required credit_query.BillSummaryReadModel summary,
    required List<BillRepaymentAllocationLine> lines,
    required List<Account> repaymentSourceAccounts,
    required DateTime occurredAt,
    String principalText = '',
    String interestText = '',
    String feeText = '',
    String discountText = '',
    String noteText = '',
    String? paidFromAccountId,
    Map<String, credit.RepaymentAmountBreakdown> manualAllocations = const {},
    bool createTransaction = true,
    String? editingRepaymentId,
    BookingRates? historicalRates,
    List<credit.BillRepaymentEditAllocation> missingAllocations = const [],
  }) {
    return BillRepaymentFormState(
      status: BillRepaymentFormLoadStatus.loaded,
      summary: summary,
      lines: lines,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: principalText,
      interestText: interestText,
      feeText: feeText,
      discountText: discountText,
      noteText: noteText,
      occurredAt: occurredAt,
      paidFromAccountId: paidFromAccountId,
      createTransaction: createTransaction,
      historicalRates: historicalRates,
      editingRepaymentId: editingRepaymentId,
      missingAllocations: List.unmodifiable(missingAllocations),
      allocationMode: BillRepaymentAllocationMode.fifo,
      manualAllocations: manualAllocations,
      submitting: false,
    );
  }

  factory BillRepaymentFormState.notFound({
    required List<Account> repaymentSourceAccounts,
  }) {
    return BillRepaymentFormState(
      status: BillRepaymentFormLoadStatus.notFound,
      repaymentSourceAccounts: repaymentSourceAccounts,
      lines: const [],
      principalText: '',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
      occurredAt: DateTime.now(),
      createTransaction: true,
      allocationMode: BillRepaymentAllocationMode.fifo,
      manualAllocations: const {},
      submitting: false,
    );
  }

  factory BillRepaymentFormState.noPending({
    required credit_query.BillSummaryReadModel summary,
    required List<Account> repaymentSourceAccounts,
  }) {
    return BillRepaymentFormState(
      status: BillRepaymentFormLoadStatus.noPending,
      summary: summary,
      repaymentSourceAccounts: repaymentSourceAccounts,
      lines: const [],
      principalText: '',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
      occurredAt: DateTime.now(),
      createTransaction: true,
      allocationMode: BillRepaymentAllocationMode.fifo,
      manualAllocations: const {},
      submitting: false,
    );
  }

  final BillRepaymentFormLoadStatus status;
  final credit_query.BillSummaryReadModel? summary;
  final List<Account> repaymentSourceAccounts;
  final List<BillRepaymentAllocationLine> lines;

  /// Controller initialization snapshot. User edits remain in the View.
  final String principalText;
  final String interestText;
  final String feeText;
  final String discountText;
  final String noteText;
  final DateTime occurredAt;
  final String? paidFromAccountId;
  final BookingRates? historicalRates;
  final String? editingRepaymentId;
  final bool createTransaction;
  final BillRepaymentAllocationMode allocationMode;
  final Map<String, credit.RepaymentAmountBreakdown> manualAllocations;
  final List<credit.BillRepaymentEditAllocation> missingAllocations;
  final bool submitting;

  bool get isLoaded => status == BillRepaymentFormLoadStatus.loaded;

  credit.RepaymentAmountBreakdown get missingAllocationTotal =>
      _totalAllocations(missingAllocations, currency);

  List<Account> get repaymentAccounts {
    final accountId = summary?.accountId;
    return _repaymentAccounts(repaymentSourceAccounts, accountId, currency);
  }

  Currency get currency =>
      summary?.expectedPrincipal.currency ?? defaultInputCurrency;

  credit.RepaymentAmountBreakdown get pendingBreakdown =>
      _pendingBreakdown(lines, currency);

  credit.RepaymentAmountBreakdown manualAllocation(String billItemId) {
    final currency = lines
        .where((line) => line.billItemId == billItemId)
        .firstOrNull
        ?.expected
        .principal
        .currency;
    return manualAllocations[billItemId] ??
        credit.RepaymentAmountBreakdown.zeroFor(currency ?? this.currency);
  }

  BillRepaymentFormState copyWith({
    DateTime? occurredAt,
    Object? paidFromAccountId = _sentinel,
    bool? createTransaction,
    BillRepaymentAllocationMode? allocationMode,
    Map<String, credit.RepaymentAmountBreakdown>? manualAllocations,
    List<credit.BillRepaymentEditAllocation>? missingAllocations,
    bool? submitting,
  }) {
    return BillRepaymentFormState(
      status: status,
      summary: summary,
      repaymentSourceAccounts: repaymentSourceAccounts,
      lines: lines,
      principalText: principalText,
      interestText: interestText,
      feeText: feeText,
      discountText: discountText,
      noteText: noteText,
      occurredAt: occurredAt ?? this.occurredAt,
      paidFromAccountId: paidFromAccountId == _sentinel
          ? this.paidFromAccountId
          : paidFromAccountId as String?,
      historicalRates: historicalRates,
      editingRepaymentId: editingRepaymentId,
      createTransaction: createTransaction ?? this.createTransaction,
      allocationMode: allocationMode ?? this.allocationMode,
      manualAllocations: manualAllocations ?? this.manualAllocations,
      missingAllocations: missingAllocations == null
          ? this.missingAllocations
          : List.unmodifiable(missingAllocations),
      submitting: submitting ?? this.submitting,
    );
  }
}

List<BillRepaymentAllocationLine> _allocationLines(
  credit_query.BillDetailReadModel detail, {
  List<credit.BillRepaymentEditAllocation>? editing,
}) {
  final editingByItem = {
    for (final allocation
        in editing ?? const <credit.BillRepaymentEditAllocation>[])
      if (allocation.billItemId != null)
        allocation.billItemId!: allocation.allocated,
  };
  return [
    for (final item in detail.items)
      if (item.status != credit.BillItemStatus.skipped &&
          (detail.summary.status == credit.BillStatus.settled ||
              item.status == credit.BillItemStatus.pending ||
              item.status == credit.BillItemStatus.partiallyPaid ||
              editingByItem.containsKey(item.id)))
        BillRepaymentAllocationLine(
          billItemId: item.id,
          itemType: item.itemType,
          repaymentDate: item.repaymentDate,
          label: billItemCompactName(item),
          expected: credit.RepaymentAmountBreakdown(
            principal: item.expectedPrincipal,
            interest: item.expectedInterest,
            fee: item.expectedFee,
            discount: Money.zero(item.expectedPrincipal.currency),
          ),
          alreadyAllocated: _remainingAllocatedAmount(
            item.allocated,
            editingByItem[item.id] ??
                credit.RepaymentAmountDto.zeroFor(
                  item.expectedPrincipal.currency,
                ),
          ),
        ),
  ];
}

BillRepaymentAllocationReview _allocationReview({
  required List<BillRepaymentAllocationLine> lines,
  required BillRepaymentAllocationMode mode,
  required credit.RepaymentAmountBreakdown amount,
}) {
  final allocator = BillRepaymentAllocator(lines: lines);
  final review = allocator.suggest(mode: mode, amount: amount);
  if (!_hasPositivePart(review.unallocated) || lines.isEmpty) {
    return review;
  }

  final allocations = {
    for (final allocation in review.allocations)
      allocation.billItemId: allocation.allocated,
  };
  final targetId = allocations.isNotEmpty
      ? allocations.keys.first
      : lines.first.billItemId;
  allocations[targetId] = _add(allocations[targetId], review.unallocated);
  return allocator.reviewManual(
    amount: amount,
    allocations: [
      for (final line in lines)
        if (allocations[line.billItemId] != null)
          BillRepaymentAllocationDraft(
            billItemId: line.billItemId,
            allocated: allocations[line.billItemId]!,
          ),
    ],
  );
}

Map<String, credit.RepaymentAmountBreakdown> _manualAmountsFromEditAllocations(
  List<credit.BillRepaymentEditAllocation> allocations,
) {
  return {
    for (final allocation in allocations)
      if (allocation.billItemId != null)
        allocation.billItemId!: credit.RepaymentAmountBreakdown(
          principal: allocation.allocated.principal,
          interest: allocation.allocated.interest,
          fee: allocation.allocated.fee,
          discount: allocation.allocated.discount,
        ),
  };
}

Map<String, credit.RepaymentAmountBreakdown> _manualAmountsFromDrafts(
  List<BillRepaymentAllocationDraft> allocations,
) {
  return {
    for (final allocation in allocations)
      allocation.billItemId: allocation.allocated,
  };
}

credit.RepaymentAmountBreakdown _pendingBreakdown(
  List<BillRepaymentAllocationLine> lines,
  Currency fallbackCurrency,
) {
  final currency = lines.isNotEmpty
      ? lines.first.expected.principal.currency
      : fallbackCurrency;
  return lines.fold(
    credit.RepaymentAmountBreakdown.zeroFor(currency),
    (sum, line) =>
        sum +
        credit.RepaymentAmountBreakdown(
          principal: Money(
            minorUnits: line.remainingPrincipal,
            currency: currency,
          ),
          interest: Money(
            minorUnits: line.remainingInterest,
            currency: currency,
          ),
          fee: Money(minorUnits: line.remainingFee, currency: currency),
          discount: Money.zero(currency),
        ),
  );
}

credit.RepaymentAmountBreakdown _add(
  credit.RepaymentAmountBreakdown? current,
  credit.RepaymentAmountBreakdown addition,
) {
  final value =
      current ??
      credit.RepaymentAmountBreakdown.zeroFor(addition.principal.currency);
  return credit.RepaymentAmountBreakdown(
    principal: value.principal + addition.principal,
    interest: value.interest + addition.interest,
    fee: value.fee + addition.fee,
    discount: value.discount + addition.discount,
  );
}

bool _hasPositivePart(credit.RepaymentAmountBreakdown value) {
  return value.principal.minorUnits > 0 ||
      value.interest.minorUnits > 0 ||
      value.fee.minorUnits > 0 ||
      value.discount.minorUnits > 0;
}

bool _hasNonZeroPart(credit.RepaymentAmountBreakdown value) {
  return value.principal.minorUnits != 0 ||
      value.interest.minorUnits != 0 ||
      value.fee.minorUnits != 0 ||
      value.discount.minorUnits != 0;
}

List<Account> _repaymentAccounts(
  List<Account> accounts,
  String? liabilityId,
  Currency currency,
) {
  return accounts
      .where(
        (account) =>
            account.id != liabilityId && account.balance.currency == currency,
      )
      .toList();
}

String? _selectedId(String? id, List<Account> accounts) {
  if (id != null && accounts.any((account) => account.id == id)) return id;
  return accounts.isEmpty ? null : accounts.first.id;
}

credit.RepaymentAmountBreakdown _totalAllocations(
  Iterable<credit.BillRepaymentEditAllocation> allocations,
  Currency currency,
) {
  return allocations.fold(
    credit.RepaymentAmountBreakdown.zeroFor(currency),
    (sum, allocation) =>
        sum +
        credit.RepaymentAmountBreakdown(
          principal: allocation.allocated.principal,
          interest: allocation.allocated.interest,
          fee: allocation.allocated.fee,
          discount: allocation.allocated.discount,
        ),
  );
}

class BillRepaymentFormArgs {
  const BillRepaymentFormArgs.create(this.billId) : repaymentId = null;

  const BillRepaymentFormArgs.edit(this.repaymentId) : billId = null;

  final String? billId;
  final String? repaymentId;

  @override
  bool operator ==(Object other) =>
      other is BillRepaymentFormArgs &&
      other.billId == billId &&
      other.repaymentId == repaymentId;

  @override
  int get hashCode => Object.hash(billId, repaymentId);
}

credit.RepaymentAmountBreakdown _remainingAllocatedAmount(
  credit.RepaymentAmountDto left,
  credit.RepaymentAmountDto right,
) {
  return credit.RepaymentAmountBreakdown(
    principal: left.principal - right.principal,
    interest: left.interest - right.interest,
    fee: left.fee - right.fee,
    discount: left.discount - right.discount,
  );
}

credit.RepaymentAmountBreakdown? _amountFromText({
  required String principalText,
  required String interestText,
  required String feeText,
  required String discountText,
  required Currency currency,
}) {
  final principal = _parseOptionalNonNegativeMoney(principalText, currency);
  final interest = _parseOptionalNonNegativeMoney(interestText, currency);
  final fee = _parseOptionalNonNegativeMoney(feeText, currency);
  final discount = _parseOptionalNonNegativeMoney(discountText, currency);
  if (principal == null ||
      interest == null ||
      fee == null ||
      discount == null) {
    return null;
  }
  return credit.RepaymentAmountBreakdown(
    principal: principal,
    interest: interest,
    fee: fee,
    discount: discount,
  );
}

Money? _parseOptionalNonNegativeMoney(String value, Currency currency) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return Money.zero(currency);
  final money = Money.tryParse(trimmed, currency: currency);
  return money != null && money.minorUnits >= 0 ? money : null;
}

String _optionalDefaultText(Money money) {
  return money.minorUnits > 0 ? money.format() : '';
}

const Object _sentinel = Object();
