import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rational/rational.dart';

import '../../../../app/provider.dart';
import '../../../../application/credit/credit_command_api.dart';
import '../../../../application/ledger/ledger_command_api.dart';
import '../../../../application/ledger/ledger_query_api.dart';
import '../../../../application/orchestration/orchestration_command_api.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/booking_rates.dart';
import '../../../../core/money/currency.dart';
import '../../../../core/patch/patch.dart';
import '../../../../core/text/text_normalizer.dart';
import '../../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../amortization/presentation/amortization_configuration_draft.dart';
import '../../../amortization/provider/amortization_providers.dart';
import '../../../shared/provider/counterparty_providers.dart';
import '../../../shared/provider/ledger_query_providers.dart';
import '../../../shared/provider/tag_providers.dart';
import '../../../shared/provider/book_providers.dart';
import '../../../shared/provider/booking_quote_provider.dart';
import '../../../shared/view_model/action_guard.dart';
import '../../../shared/view_model/tag_selection.dart';
import '../../../shared/view_model/ui_action_outcome.dart';
import '../../presentation/transaction_form_presentation.dart';
import '../../presentation/transaction_form_prefill.dart';
import 'transaction_account_options.dart';
import 'transaction_form_helpers.dart';
import 'transaction_form_state.dart';

export 'transaction_form_state.dart';

part 'transaction_form_common_interactions.dart';
part 'transaction_form_expense_scene_interactions.dart';
part 'transaction_form_installment_interactions.dart';
part 'transaction_form_ledger_interactions.dart';
part 'workflow/transaction_form_workflow.dart';
part 'workflow/transaction_form_command_support.dart';
part 'workflow/transaction_ledger_workflow.dart';
part 'workflow/expense_scene_workflow.dart';
part 'workflow/consumption_installment_workflow.dart';
part 'workflow/amortization_form_workflow.dart';
part 'transaction_form_view_model.g.dart';

final _logger = Logger('feature.transaction.form');

@riverpod
Future<AdvanceCase?> advanceCaseForForm(Ref ref, String advanceCaseId) {
  return ref.watch(advanceCaseQueryServiceProvider).findById(advanceCaseId);
}

@riverpod
class TransactionFormViewModel extends _$TransactionFormViewModel {
  TransactionFormState? _initializedState;
  String? _editTransactionId;
  String? _editAmortizationPlanId;
  bool _fromRecognition = false;
  int _defaultAccountRequestRevision = 0;

  TransactionFormState? get _currentState => state.asData?.value;

  Future<UiActionOutcome<TagView>> createTag(String name) {
    return createTagForSelection(
      ref,
      name,
      onCreated: (tag) {
        _update(
          (current) =>
              current.copyWith(tags: withCreatedTag(current.tags, tag)),
        );
      },
    );
  }

  Future<UiActionOutcome<CounterpartyView>> createCounterparty(String name) {
    return guardUiAction(_logger, 'Create counterparty', () async {
      final id = await ref
          .read(counterpartyApplicationServiceProvider)
          .createCounterparty(name);
      return CounterpartyView(id: id, name: name);
    });
  }

  Future<String?> _findLastUsedSettlementAccountId(String categoryId) {
    return ref
        .read(transactionQueryServiceProvider)
        .findLastUsedSettlementAccountId(categoryId);
  }

  @override
  AsyncValue<TransactionFormState?> build({
    TransactionFormPrefill? prefill,
    String? editTransactionId,
    TransactionFormMode initialMode = TransactionFormMode.expense,
    String? initialFromAccountId,
    String? initialToAccountId,
    String? initialLiabilityAccountId,
    AmortizationKind? initialAmortizationKind,
    String? initialAmortizationDeferralAccountId,
  }) {
    _fromRecognition = prefill != null;
    _editTransactionId = editTransactionId;
    final accountOptionsAsync = ref.watch(transactionAccountOptionsProvider);
    final inputAccountOptions = _fromRecognition
        ? accountOptionsAsync.value?.inCurrency(Currency.cny)
        : accountOptionsAsync.value;
    final expenseTreeAsync = ref.watch(
      categoryTreeProvider(AccountType.expense),
    );
    final incomeTreeAsync = ref.watch(categoryTreeProvider(AccountType.income));
    final editDetailAsync = editTransactionId == null
        ? null
        : ref.watch(transactionDetailProvider(editTransactionId));
    final accountsByIdAsync = editTransactionId == null
        ? null
        : ref.watch(accountsByIdProvider);
    final bookSelectionAsync = ref.watch(bookSelectionViewModelProvider);
    final canSelectBook =
        bookSelectionAsync is AsyncData<BookSelectionState> &&
        !bookSelectionAsync.value.submitting;
    final tagsAsync = ref.watch(tagListProvider);
    final counterpartiesAsync = ref.watch(counterpartyListProvider);
    final editTagIdsAsync = editTransactionId == null
        ? null
        : ref.watch(transactionTagIdsProvider(editTransactionId));

    final initializedState = _initializedState;
    if (initializedState != null) {
      final next = _withBookingQuotes(
        _refreshReferenceData(
          initializedState,
          bookOptions: bookSelectionAsync.value?.books,
          canSelectBook: canSelectBook,
          accountOptions: inputAccountOptions,
          expenseTree: expenseTreeAsync.value,
          incomeTree: incomeTreeAsync.value,
          tags: tagsAsync.value,
          counterparties: counterpartiesAsync.value,
        ),
      );
      _initializedState = next;
      return AsyncValue.data(next);
    }

    if (editTransactionId == null) {
      if (bookSelectionAsync case AsyncError(:final error, :final stackTrace)) {
        return AsyncValue.error(error, stackTrace);
      }
      if (bookSelectionAsync.isLoading || !bookSelectionAsync.hasValue) {
        return const AsyncValue.loading();
      }
      return AsyncValue.data(
        _initializedState ??= _withBookingQuotes(
          TransactionFormState.initial(
            bookingRates: BookingRates.baseOnly(
              ref.watch(ledgerBaseCurrencyProvider),
            ),
            bookId: bookSelectionAsync.requireValue.currentBook.id,
            bookOptions: bookSelectionAsync.requireValue.books,
            canSelectBook: canSelectBook,
            prefill: prefill,
            mode: initialMode,
            fromAccountId: initialFromAccountId,
            toAccountId: initialToAccountId,
            liabilityAccountId: initialLiabilityAccountId,
            initialAmortizationKind: initialAmortizationKind,
            initialAmortizationDeferralAccountId:
                initialAmortizationDeferralAccountId,
            accountOptions:
                inputAccountOptions ?? TransactionAccountOptions.empty(),
            expenseTree: expenseTreeAsync.value ?? const <CategoryNode>[],
            incomeTree: incomeTreeAsync.value ?? const <CategoryNode>[],
            tags: tagsAsync.value ?? const <TagView>[],
            counterparties:
                counterpartiesAsync.value ?? const <CounterpartyView>[],
          ),
        ),
      );
    }

    final queries = <AsyncValue<dynamic>>[
      accountOptionsAsync,
      expenseTreeAsync,
      incomeTreeAsync,
      tagsAsync,
      counterpartiesAsync,
      ?editDetailAsync,
      ?accountsByIdAsync,
      ?editTagIdsAsync,
    ];
    for (final query in queries) {
      if (query case AsyncError(:final error, :final stackTrace)) {
        return AsyncValue.error(error, stackTrace);
      }
    }
    if (queries.any((query) => !query.hasValue)) {
      return const AsyncValue.loading();
    }

    final accountOptions = accountOptionsAsync.requireValue;
    final expenseTree = expenseTreeAsync.requireValue;
    final incomeTree = incomeTreeAsync.requireValue;

    final detail = editDetailAsync!.requireValue;
    if (detail == null) return const AsyncValue.data(null);
    if (detail.ownership?.ownerType == installmentOwnerType) {
      return const AsyncValue.data(null);
    }
    if (detail.ownership?.ownerType == orchestrationAmortizationOwnerType) {
      final planAsync = ref.watch(
        amortizationPlanProvider(detail.ownership!.ownerId),
      );
      if (planAsync case AsyncError(:final error, :final stackTrace)) {
        return AsyncValue.error(error, stackTrace);
      }
      if (!planAsync.hasValue) return const AsyncValue.loading();
      final plan = planAsync.requireValue;
      if (plan == null || plan.status == AmortizationStatus.terminated) {
        return const AsyncValue.data(null);
      }
      final initialDetailAsync = ref.watch(
        transactionDetailProvider(plan.initialTransactionId),
      );
      final initialTagIdsAsync = ref.watch(
        transactionTagIdsProvider(plan.initialTransactionId),
      );
      final amortizationQueries = <AsyncValue<dynamic>>[
        initialDetailAsync,
        initialTagIdsAsync,
      ];
      for (final query in amortizationQueries) {
        if (query case AsyncError(:final error, :final stackTrace)) {
          return AsyncValue.error(error, stackTrace);
        }
      }
      if (amortizationQueries.any((query) => !query.hasValue)) {
        return const AsyncValue.loading();
      }
      final initialDetail = initialDetailAsync.requireValue;
      if (initialDetail == null) return const AsyncValue.data(null);
      _editAmortizationPlanId = plan.id;
      return AsyncValue.data(
        _initializedState ??= _withBookingQuotes(
          TransactionFormState.fromAmortizationPlan(
            plan: plan,
            initialTransaction: initialDetail,
            accountOptions: accountOptions,
            expenseTree: expenseTree,
            incomeTree: incomeTree,
            tags: tagsAsync.requireValue,
            counterparties: counterpartiesAsync.requireValue,
            initialTagIds: initialTagIdsAsync.requireValue,
          ),
        ),
      );
    }
    if (!supportsTransactionFormEdit(detail.businessPurpose)) {
      return const AsyncValue.data(null);
    }
    final ownership = detail.ownership;
    final advanceCaseAsync =
        ownership?.ownerType == orchestrationAdvanceOwnerType
        ? ref.watch(advanceCaseForFormProvider(ownership!.ownerId))
        : null;
    if (advanceCaseAsync case AsyncError(:final error, :final stackTrace)) {
      return AsyncValue.error(error, stackTrace);
    }
    if (advanceCaseAsync != null && !advanceCaseAsync.hasValue) {
      return const AsyncValue.loading();
    }
    final advanceCase = advanceCaseAsync?.requireValue;
    final snapshot = transactionFormEditSnapshot(
      detail: detail,
      expenseTree: expenseTree,
      incomeTree: incomeTree,
      accountsById: accountsByIdAsync!.requireValue,
      advanceCase: advanceCase,
    );
    return AsyncValue.data(
      _initializedState ??= _withBookingQuotes(
        TransactionFormState.fromEditSnapshot(
          transferOutgoing: detail.businessPurpose == BusinessPurpose.transfer
              ? transactionAllocationsOf(detail, TransactionRole.settlementOut)
              : const [],
          transferIncoming: detail.businessPurpose == BusinessPurpose.transfer
              ? transactionAllocationsOf(detail, TransactionRole.settlementIn)
              : const [],
          bookingRates: detail.bookingRates,
          incomingPrincipal: detail.businessPurpose == BusinessPurpose.transfer
              ? detail.amountOf(TransactionRole.settlementIn)
              : null,
          bookId: detail.bookId,
          snapshot: snapshot,
          accountOptions: accountOptions,
          expenseTree: expenseTree,
          incomeTree: incomeTree,
          tags: tagsAsync.value ?? const <TagView>[],
          counterparties:
              counterpartiesAsync.value ?? const <CounterpartyView>[],
          initialTagIds: editTagIdsAsync!.requireValue,
        ),
      ),
    );
  }

  void selectBook(String bookId) =>
      _update((current) => current.copyWith(bookId: bookId));

  TransactionFormState _withBookingQuotes(TransactionFormState current) {
    if (current.bookingCurrencies.every(current.bookingRates.isBase)) {
      return current;
    }
    final quotes = ref.watch(bookingQuotesProvider).value?.quotes ?? {};
    return current.copyWith(
      rateDraft: current.rateDraft.withQuotes(
        quotes,
        DateTime.now(),
        baseCurrency: current.bookingRates.baseCurrency,
      ),
    );
  }

  void setBookingRate(Currency currency, Rational? rate) => _update(
    (current) =>
        current.copyWith(rateDraft: current.rateDraft.confirm(currency, rate)),
  );

  Future<SubmitOutcome> submit({
    String? incomingText,
    required String amountText,
    required String noteText,
    String? feeText,
    String? discountText,
    ConsumptionInstallmentConfiguration? consumptionInstallment,
    AmortizationConfigurationDraft? amortizationConfiguration,
  }) async {
    var current = state.asData?.value;
    if (current == null) return _invalidCommand('交易表单尚未加载');
    if (_fromRecognition &&
        current.bookingCurrencies.any((currency) => currency != Currency.cny)) {
      return _invalidCommand('截图记账使用人民币，请选择人民币账户');
    }
    if (_fromRecognition && current.entryMode == TransactionEntryMode.normal) {
      final settlementId = current.mode == TransactionFormMode.expense
          ? current.fromAccountId
          : current.toAccountId;
      if ((current.mode == TransactionFormMode.expense ||
              current.mode == TransactionFormMode.income) &&
          selectedAccountId(
                settlementId,
                current.mode == TransactionFormMode.expense
                    ? current.expenseSettlementAccounts
                    : current.settlementAccounts,
              ) ==
              null) {
        return _invalidCommand('请选择付款或收款账户');
      }
      if (current.mode == TransactionFormMode.transfer &&
          (selectedAccountId(
                    current.fromAccountId,
                    current.settlementAccounts,
                  ) ==
                  null ||
              selectedAccountId(
                    current.toAccountId,
                    current.settlementAccounts,
                  ) ==
                  null)) {
        return _invalidCommand('请选择转出和转入账户');
      }
    }
    final unit = current.originalCurrency;
    final amount = Money.tryParse(amountText, currency: unit);
    if (amount == null || amount.minorUnits <= 0) {
      return _invalidCommand('请输入有效金额');
    }
    final currencyError = _accountCurrencyError(current);
    if (currencyError != null) return _invalidCommand(currencyError);
    if (current.mode == TransactionFormMode.transfer) {
      final other = current.transferCurrency(incoming: true);
      final incoming = other == unit
          ? amount
          : Money.tryParse(incomingText, currency: other);
      if (incoming == null || incoming.minorUnits <= 0) {
        return _invalidCommand('请输入实际到账金额（${other.code}）');
      }
      for (final (rows, total, label) in [
        (current.transferOutgoing, amount, '转出'),
        (current.transferIncoming, incoming, '转入'),
      ]) {
        if (rows.isNotEmpty &&
            (rows.any(
                  (r) =>
                      r.amount.currency != total.currency ||
                      r.amount.minorUnits <= 0,
                ) ||
                sumAllocations(rows) != total)) {
          return _invalidCommand(
            '$label 分配合计必须等于 ${total.format()} ${total.currency.code}',
          );
        }
      }
      final base = current.bookingRates.baseCurrency;
      if (unit != other && (unit == base || other == base)) {
        final original = unit == base ? incoming : amount;
        final baseAmount = unit == base ? amount : incoming;
        current = current.copyWith(
          rateDraft: current.rateDraft.confirm(
            original.currency,
            BookingRates.confirmedRate(original, baseAmount),
          ),
        );
      }
      current = current.copyWith(incomingPrincipal: incoming);
    }
    final rates = current.rateDraft.resolve(
      current.bookingCurrencies,
      baseCurrency: current.bookingRates.baseCurrency,
    );
    if (rates == null) {
      final missing = current.rateDraft.missing(
        current.bookingCurrencies,
        baseCurrency: current.bookingRates.baseCurrency,
      )!;
      return _invalidCommand(
        '缺少 ${missing.code}→${current.bookingRates.baseCurrency.code} 汇率',
      );
    }
    current = current.copyWith(bookingRates: rates);
    final effectiveAmortizationConfiguration = current.isAmortization
        ? amortizationConfiguration ??
              current.initialValues.amortizationConfiguration ??
              AmortizationConfigurationDraft.defaultFor(current.occurredAt)
        : amortizationConfiguration;
    Money? feeAmount;
    if ((current.mode == TransactionFormMode.transfer ||
            current.isAmortization) &&
        feeText != null) {
      final trimmedFee = feeText.trim();
      if (trimmedFee.isEmpty) {
        feeAmount = Money.zero(unit);
      } else {
        final parsedFee = Money.tryParse(trimmedFee, currency: unit);
        if (parsedFee == null || parsedFee.minorUnits < 0) {
          return _invalidCommand('请输入有效手续费');
        }
        feeAmount = parsedFee;
      }
    }
    Money? discountAmount;
    if (current.mode == TransactionFormMode.transfer && discountText != null) {
      final trimmedDiscount = discountText.trim();
      if (trimmedDiscount.isEmpty) {
        discountAmount = Money.zero(unit);
      } else {
        final parsedDiscount = Money.tryParse(trimmedDiscount, currency: unit);
        if (parsedDiscount == null || parsedDiscount.minorUnits < 0) {
          return _invalidCommand('请输入有效优惠');
        }
        if (parsedDiscount.minorUnits > amount.minorUnits) {
          return _invalidCommand('优惠不能超过转账金额');
        }
        discountAmount = parsedDiscount;
      }
    }
    final actualOutflow =
        amount +
        (feeAmount ?? Money.zero(unit)) -
        (discountAmount ?? Money.zero(unit));
    if (current.mode == TransactionFormMode.transfer &&
        actualOutflow.minorUnits <= 0) {
      return _invalidCommand('实际扣款必须大于 0');
    }

    final submitted = current;
    _update((current) => current.copyWith(submitting: true));
    try {
      return await guardSubmit(_logger, 'Transaction form submit', () async {
        final workflow = _TransactionFormWorkflowDispatcher(
          postingService: ref.read(transactionPostingAppServiceProvider),
          editService: ref.read(transactionEditAppServiceProvider),
          advanceService: ref.read(advanceOrchestrationAppServiceProvider),
          consumptionInstallmentService: ref.read(
            consumptionInstallmentAppServiceProvider,
          ),
          amortizationService: ref.read(amortizationPlanAppServiceProvider),
        );
        final editTransactionId = _editTransactionId;
        if (editTransactionId == null) {
          await workflow.create(
            state: submitted,
            amount: amount,
            feeAmount: feeAmount,
            discountAmount: discountAmount,
            note: trimToNull(noteText),
            consumptionInstallment: consumptionInstallment,
            amortizationConfiguration: effectiveAmortizationConfiguration,
          );
        } else {
          await workflow.edit(
            state: submitted,
            transactionId: editTransactionId,
            amortizationPlanId: _editAmortizationPlanId,
            amount: amount,
            feeAmount: feeAmount,
            discountAmount: discountAmount,
            note: trimToNull(noteText),
            amortizationConfiguration: effectiveAmortizationConfiguration,
          );
          final planId = _editAmortizationPlanId;
          if (planId != null) {
            ref
              ..invalidate(amortizationPlanProvider(planId))
              ..invalidate(amortizationPlansProvider())
              ..invalidate(transactionDetailProvider(editTransactionId));
          }
        }
      });
    } finally {
      _update((current) => current.copyWith(submitting: false));
    }
  }

  Future<UiActionOutcome<void>> deleteTransaction(String transactionId) async {
    _update((current) => current.copyWith(submitting: true));
    try {
      return await guardUiAction(_logger, 'Transaction delete', () async {
        final planId = _editAmortizationPlanId;
        if (planId != null) {
          await ref
              .read(amortizationPlanAppServiceProvider)
              .deletePlan(DeleteAmortizationPlanCommand(planId: planId));
          ref
            ..invalidate(amortizationPlanProvider(planId))
            ..invalidate(amortizationPlansProvider());
          return;
        }
        await ref
            .read(transactionEditAppServiceProvider)
            .deleteTransaction(
              DeleteTransactionCommand(transactionId: transactionId),
            );
      });
    } finally {
      _update((current) => current.copyWith(submitting: false));
    }
  }

  String? _accountCurrencyError(TransactionFormState current) {
    final unit = current.originalCurrency;
    final ids = <String?>{};
    switch (current.mode) {
      case TransactionFormMode.transfer:
        return null;
      case TransactionFormMode.expense:
      case TransactionFormMode.income:
        if (current.entryMode == TransactionEntryMode.allocated) {
          ids.addAll(current.settlementAllocations.map((a) => a.accountId));
        } else {
          ids.add(
            effectiveAccountId(
              current.mode == TransactionFormMode.expense
                  ? current.fromAccountId
                  : current.toAccountId,
              current.mode == TransactionFormMode.expense &&
                      current.expenseScene ==
                          TransactionExpenseScene.consumptionInstallment
                  ? current.creditAccounts
                  : current.mode == TransactionFormMode.expense
                  ? current.expenseSettlementAccounts
                  : current.settlementAccounts,
            ),
          );
        }
        if (current.isAmortization) {
          ids.add(current.amortizationDeferralAccountId);
        }
        if (current.mode == TransactionFormMode.expense &&
            current.expenseScene.isAdvance) {
          ids.add(current.advanceReceivableAccountId);
        }
      case TransactionFormMode.borrowing:
        ids.addAll([
          effectiveAccountId(
            current.liabilityAccountId,
            current.liabilityAccounts,
          ),
          effectiveAccountId(current.toAccountId, current.fundAccounts),
        ]);
      case TransactionFormMode.lending:
        ids.addAll([
          effectiveAccountId(
            current.ordinaryReceivableAccountId,
            current.ordinaryReceivableAccounts,
          ),
          effectiveAccountId(current.fromAccountId, current.fundAccounts),
        ]);
    }
    final accounts = [
      ...current.settlementAccounts,
      ...current.fundAccounts,
      ...current.liabilityAccounts,
      ...current.ordinaryReceivableAccounts,
      ...current.advanceReceivableAccounts,
      ...current.prepaidExpenseAccounts,
      ...current.deferredIncomeAccounts,
    ];
    return accounts.any((a) => ids.contains(a.id) && a.balance.currency != unit)
        ? '参与账户必须使用 ${unit.code}；跨币收付请使用转账'
        : null;
  }

  void _update(TransactionFormState Function(TransactionFormState) update) {
    final current = state.asData?.value;
    if (current == null) return;
    var next = update(current);
    next = next.copyWith(
      rateDraft: next.rateDraft.retain(next.bookingCurrencies),
    );
    _initializedState = next;
    state = AsyncValue.data(next);
    if (current.bookingCurrencies.any((c) => !current.bookingRates.isBase(c)) !=
        next.bookingCurrencies.any((c) => !next.bookingRates.isBase(c))) {
      ref.invalidateSelf();
    }
  }

  TransactionFormState _refreshReferenceData(
    TransactionFormState current, {
    required List<Book>? bookOptions,
    required bool canSelectBook,
    required TransactionAccountOptions? accountOptions,
    required List<CategoryNode>? expenseTree,
    required List<CategoryNode>? incomeTree,
    required List<TagView>? tags,
    required List<CounterpartyView>? counterparties,
  }) {
    final next = current.copyWith(
      bookOptions: bookOptions,
      canSelectBook: canSelectBook,
      accountOptions: accountOptions,
      expenseTree: expenseTree,
      incomeTree: incomeTree,
      tags: tags,
      counterparties: counterparties,
      expenseRootId:
          current.expenseRootId ??
          (_fromRecognition && expenseTree != null
              ? rootCategoryId(expenseTree, current.expenseCategoryId)
              : null),
      incomeRootId:
          current.incomeRootId ??
          (_fromRecognition && incomeTree != null
              ? rootCategoryId(incomeTree, current.incomeCategoryId)
              : null),
    );
    if (!next.isAmortization) return next;
    return next.copyWith(
      fromAccountId: next.mode == TransactionFormMode.expense
          ? effectiveAccountId(next.fromAccountId, next.settlementAccounts)
          : next.fromAccountId,
      toAccountId: next.mode == TransactionFormMode.income
          ? effectiveAccountId(next.toAccountId, next.settlementAccounts)
          : next.toAccountId,
      amortizationDeferralAccountId: effectiveAccountId(
        next.amortizationDeferralAccountId,
        next.amortizationDeferralAccounts,
      ),
    );
  }

  SubmitOutcome _invalidCommand(String message) {
    return SubmitOutcome.failure(
      UiError(
        code: LedgerErrorCode.transactionInvalidCommand.code,
        message: message,
      ),
    );
  }

  BusinessException _invalidCommandException(String message) {
    return BusinessException(
      LedgerErrorCode.transactionInvalidCommand,
      message: message,
    );
  }
}
