import '../../../../core/money/currency.dart';
import '../../../../core/money/booking_rates.dart';
import '../../../../app/financial_data_providers.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../app/provider.dart';
import '../../../../application/credit/credit_command_api.dart';
import '../../../../application/ledger/ledger_command_api.dart';
import '../../../../application/ledger/ledger_query_api.dart';
import '../../../../application/orchestration/orchestration_command_api.dart';
import '../../../../application/transaction_view/transaction_view_query_api.dart';
import '../../../../core/error/app_exception.dart';
import '../../../../core/money/money.dart';
import '../../../../core/patch/patch.dart';
import '../../../../core/text/text_normalizer.dart';
import '../../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../../shared/account_profile/account_selection_policy.dart';
import '../../../../shared/account_profile/account_selection_purpose.dart';
import 'package:smartflow/feature/shared/presentation/account_lookup.dart';
import 'package:smartflow/feature/amortization/provider/amortization_providers.dart';
import '../../../shared/provider/ledger_query_providers.dart';
import '../../../shared/provider/book_providers.dart';
import '../../../shared/view_model/action_guard.dart';
import '../../../shared/view_model/tag_selection.dart';
import '../../../shared/view_model/ui_action_outcome.dart';
import '../../../credit/provider/installment_query_providers.dart';
import 'transaction_detail_state.dart';
import 'transaction_detail_state_builder.dart';

part 'transaction_detail_action_dispatcher.dart';
part 'transaction_detail_action_support.dart';
part 'transaction_detail_advance_actions.dart';
part 'transaction_detail_amortization_actions.dart';
part 'transaction_detail_credit_repayment_actions.dart';
part 'transaction_detail_installment_actions.dart';
part 'transaction_detail_view_model.g.dart';

final _logger = Logger('feature.transaction.detail');

@visibleForTesting
Object createTransactionDetailActionDispatcherForTesting({
  required TransactionDetailContext context,
  required TransactionEditAppService editService,
  required TransactionUpdateAppService updateService,
  required InstallmentContractAppService installmentAppService,
  required DisbursementInstallmentAppService disbursementInstallmentAppService,
  required ConsumptionInstallmentAppService consumptionInstallmentAppService,
  required BillRepaymentAppService billRepaymentAppService,
  required InstallmentPrepaymentAppService installmentPrepaymentAppService,
  required AccountRepaymentAppService accountRepaymentAppService,
  AdvanceOrchestrationAppService? advanceAppService,
  AmortizationPlanAppService? amortizationAppService,
}) {
  return _createTransactionDetailActionDispatcher(
    context: context,
    editService: editService,
    updateService: updateService,
    installmentAppService: installmentAppService,
    disbursementInstallmentAppService: disbursementInstallmentAppService,
    consumptionInstallmentAppService: consumptionInstallmentAppService,
    billRepaymentAppService: billRepaymentAppService,
    installmentPrepaymentAppService: installmentPrepaymentAppService,
    accountRepaymentAppService: accountRepaymentAppService,
    advanceAppService: advanceAppService,
    amortizationAppService: amortizationAppService,
  );
}

@riverpod
class TransactionDetailViewModel extends _$TransactionDetailViewModel {
  Future<BookingRates> _currentBookingRates(
    Currency currency,
    Currency base,
  ) async {
    if (currency == base) return BookingRates.baseOnly(base);
    final quote = await ref
        .read(exchangeRateAppServiceProvider)
        .currentBookingQuote(currency, base);
    if (quote == null) {
      throw BusinessException(
        LedgerErrorCode.transactionInvalidCommand,
        message: '缺少 ${currency.code}→${base.code} 入账汇率',
      );
    }
    return BookingRates(base, {currency: quote.rate});
  }

  @override
  Future<TransactionDetailUiState> build(String transactionId) async {
    final detail = await ref.watch(
      transactionDetailReadModelProvider(transactionId).future,
    );
    if (detail == null) {
      return const TransactionDetailUiState.notFound();
    }

    final accountLookup = await ref.watch(accountLookupProvider.future);
    final books = await ref.watch(bookListProvider.future);
    return buildTransactionDetailLoadedState(
      detail: detail,
      accountLookup: accountLookup,
      bookOptions: books,
      bookName: books
          .firstWhere((book) => book.id == detail.context.transaction.bookId)
          .name,
    );
  }

  Future<List<Account>> accountOptions(
    AccountSelectionPurpose purpose, {
    required String currentAccountId,
  }) async {
    final accounts = await ref.read(accountQueryServiceProvider).findAccounts({
      AccountType.asset,
      AccountType.liability,
    });
    final loaded = state.asData?.value;
    final expectedCurrency = _accountLineCurrency(
      loaded is TransactionDetailLoaded ? loaded : null,
      currentAccountId,
    );
    final isTransfer =
        purpose == AccountSelectionPurpose.settlement &&
        loaded is TransactionDetailLoaded &&
        loaded.detail.businessPurpose == BusinessPurpose.transfer;
    return accounts
        .where(
          (account) =>
              (isTransfer
                  ? accountMatchesTransferSelection(account)
                  : accountMatchesSelectionPurpose(account, purpose)) &&
              (expectedCurrency == null ||
                  account.balance.currency == expectedCurrency),
        )
        .toList();
  }

  Future<UiActionOutcome<void>> delete() {
    return _runAction((loaded) {
      return _actionDispatcherFor(loaded.context).delete();
    });
  }

  Future<UiActionOutcome<void>> changeBook(String bookId) => _runAction(
    (loaded) => detailVoidOutcomeFromAction(
      () => ref
          .read(bookAppServiceProvider)
          .changeTransactionBook(
            ChangeTransactionBookCommand(
              transactionId: loaded.detail.id,
              bookId: bookId,
            ),
          ),
    ),
  );

  Future<UiActionOutcome<void>> changeNote(String? value) {
    final normalized = value == null ? null : trimToNull(value);
    return _runAction((loaded) {
      return _actionDispatcherFor(loaded.context).changeNote(normalized);
    });
  }

  Future<UiActionOutcome<TagView>> createTag(String name) =>
      createTagForSelection(ref, name);

  Future<UiActionOutcome<void>> changeTags(Set<String> tagIds) {
    return _runAction(
      (loaded) => switch (loaded.behavior.canEditTags) {
        DetailEditDenied(:final reason) => Future.value(
          detailNotEditable(reason),
        ),
        DetailEditAllowed() => detailVoidOutcomeFromAction(
          () => ref
              .read(transactionUpdateAppServiceProvider)
              .updateTags(
                UpdateTransactionTagsCommand(
                  transactionId: loaded.detail.id,
                  tagIds: tagIds,
                ),
              ),
        ),
        _ => Future.value(detailNotEditable('当前交易类型不支持修改标签')),
      },
    );
  }

  Future<UiActionOutcome<void>> changeOccurredAt(DateTime value) {
    return _runAction((loaded) {
      return _actionDispatcherFor(loaded.context).changeOccurredAt(value);
    });
  }

  Future<UiActionOutcome<void>> changePostedAt(DateTime value) {
    return _runAction((loaded) {
      return _actionDispatcherFor(loaded.context).changePostedAt(value);
    });
  }

  Future<UiActionOutcome<void>> changeAccount(
    AccountSelectionPurpose purpose,
    String accountId, {
    required String currentAccountId,
  }) {
    return _runAction((loaded) async {
      final expectedCurrency = _accountLineCurrency(loaded, currentAccountId);
      if (expectedCurrency != null) {
        final accounts = await ref
            .read(accountQueryServiceProvider)
            .findAccountsById();
        final target = accounts[accountId];
        if (target == null || target.balance.currency != expectedCurrency) {
          return detailInvalidCommand('账户币种必须为 ${expectedCurrency.code}');
        }
      }
      switch (purpose) {
        case AccountSelectionPurpose.settlement:
        case AccountSelectionPurpose.expenseSettlement:
        case AccountSelectionPurpose.fund:
        case AccountSelectionPurpose.repaymentSource:
          return _actionDispatcherFor(loaded.context).changeSettlementAccount(
            accountId,
            currentAccountId: currentAccountId,
          );
        case AccountSelectionPurpose.advanceReceivable:
          final advance = loaded.context.businessItem;
          if (advance is! AdvanceBusinessActivityItem) {
            return detailInvalidCommand('无法定位垫付编排实例');
          }
          await ref
              .read(advanceOrchestrationAppServiceProvider)
              .editAdvance(
                EditAdvanceWorkflowCommand(
                  transactionId: loaded.detail.id,
                  scenario: advance.scenario,
                  receivableAccountId: accountId,
                ),
              );
          return const UiActionOutcome.success(null);
        case AccountSelectionPurpose.ordinaryReceivable:
        case AccountSelectionPurpose.receivable:
        case AccountSelectionPurpose.prepaidExpense:
        case AccountSelectionPurpose.deferredIncome:
          return detailInvalidCommand('当前账户用途不能在交易详情页编辑');
        case AccountSelectionPurpose.repaymentTarget:
        case AccountSelectionPurpose.borrowingLiability:
          return detailInvalidCommand('当前账户用途不能在交易详情页编辑');
      }
    });
  }

  Currency? _accountLineCurrency(
    TransactionDetailLoaded? detailState,
    String? accountId,
  ) {
    if (accountId == null || detailState == null) {
      return null;
    }
    for (final line in detailState.detail.lines) {
      if (line.accountId == accountId) return line.amount.currency;
    }
    return null;
  }

  Future<UiActionOutcome<void>> toggleExcludeStats(bool value) {
    return _runAction((loaded) async {
      if (loaded.detail.parentTransactionId != null) {
        return detailNotEditable('跟随所属交易组设置，请在顶层交易修改');
      }
      await ref
          .read(transactionUpdateAppServiceProvider)
          .updateReportingFlag(
            UpdateTransactionReportingFlagCommand(
              transactionId: loaded.detail.id,
              isExcludedFromStats: value,
            ),
          );
      return const UiActionOutcome.success(null);
    });
  }

  Future<UiActionOutcome<void>> toggleExcludeBudget(bool value) {
    return _runAction((loaded) async {
      if (loaded.detail.parentTransactionId != null) {
        return detailNotEditable('跟随所属交易组设置，请在顶层交易修改');
      }
      await ref
          .read(transactionUpdateAppServiceProvider)
          .updateReportingFlag(
            UpdateTransactionReportingFlagCommand(
              transactionId: loaded.detail.id,
              isExcludedFromBudget: value,
            ),
          );
      return const UiActionOutcome.success(null);
    });
  }

  Future<UiActionOutcome<void>> submitAdvance(AdvanceSubmitInput input) {
    return _runAction((loaded) async {
      final accountLookup = AccountLookup(
        await ref.read(accountQueryServiceProvider).findAccountsById(),
      );
      final receivableAccountId = _receivableAccountId(
        loaded.detail,
        accountLookup,
      );
      if (receivableAccountId == null) {
        return detailInvalidCommand('无法定位垫付应收账户');
      }
      final receiveAccountId = input.receiveAccountId ?? receivableAccountId;
      final note = trimToNull(input.noteText);
      final service = ref.read(advanceOrchestrationAppServiceProvider);
      if (input.settleAdvance) {
        final gapExpenseAllocations =
            input.gapExpenseAllocations ??
            _defaultGapExpenseAllocations(loaded.detail, input.amount);
        await service.createSettlement(
          CreateAdvanceSettlementWorkflowCommand(
            bookingRates: await _currentBookingRates(
              input.amount.currency,
              loaded.detail.bookingRates.baseCurrency,
            ),
            bookId:
                (await ref
                        .read(bookSelectionViewModelProvider.notifier)
                        .snapshot())
                    .currentBook
                    .id,
            actualReceivedAmount: input.amount,
            advanceTransactionId: loaded.detail.id,
            receivableAccountId: receivableAccountId,
            settlementAllocations: singleAllocation(
              accountId: receiveAccountId,
              amount: input.amount,
            ),
            gapExpenseAllocations: gapExpenseAllocations,
            occurredAt: input.occurredAt,
            note: note,
          ),
        );
      } else {
        await service.createCollection(
          CreateAdvanceCollectionWorkflowCommand(
            bookingRates: await _currentBookingRates(
              input.amount.currency,
              loaded.detail.bookingRates.baseCurrency,
            ),
            bookId:
                (await ref
                        .read(bookSelectionViewModelProvider.notifier)
                        .snapshot())
                    .currentBook
                    .id,
            amount: input.amount,
            advanceTransactionId: loaded.detail.id,
            receivableAccountId: receivableAccountId,
            settlementAllocations: singleAllocation(
              accountId: receiveAccountId,
              amount: input.amount,
            ),
            occurredAt: input.occurredAt,
            note: note,
          ),
        );
      }
      return const UiActionOutcome.success(null);
    });
  }

  _TransactionDetailActionDispatcher _actionDispatcherFor(
    TransactionDetailContext context,
  ) {
    return _createTransactionDetailActionDispatcher(
      context: context,
      editService: ref.read(transactionEditAppServiceProvider),
      updateService: ref.read(transactionUpdateAppServiceProvider),
      installmentAppService: ref.read(installmentContractAppServiceProvider),
      disbursementInstallmentAppService: ref.read(
        disbursementInstallmentAppServiceProvider,
      ),
      consumptionInstallmentAppService: ref.read(
        consumptionInstallmentAppServiceProvider,
      ),
      billRepaymentAppService: ref.read(billRepaymentAppServiceProvider),
      installmentPrepaymentAppService: ref.read(
        installmentPrepaymentAppServiceProvider,
      ),
      accountRepaymentAppService: ref.read(accountRepaymentAppServiceProvider),
      advanceAppService: context.businessItem is AdvanceBusinessActivityItem
          ? ref.read(advanceOrchestrationAppServiceProvider)
          : null,
      amortizationAppService:
          context.businessItem is AmortizationBusinessActivityItem
          ? ref.read(amortizationPlanAppServiceProvider)
          : null,
    );
  }

  Future<UiActionOutcome<void>> _runAction(
    Future<UiActionOutcome<void>> Function(TransactionDetailLoaded loaded) body,
  ) async {
    final loaded = state.asData?.value;
    if (loaded is! TransactionDetailLoaded) {
      return detailInvalidCommand('交易详情尚未加载');
    }
    if (loaded.detail.ownership?.ownerType == 'investment') {
      return detailNotEditable('请通过来源投资活动更正或撤销。');
    }
    _setSubmitting(true);
    try {
      final outcome = await body(loaded);
      if (outcome is UiActionSuccess<void>) {
        _invalidateInstallmentAfterRefundChange(loaded.detail);
        final item = loaded.context.businessItem;
        if (item is AmortizationBusinessActivityItem) {
          ref
            ..invalidate(amortizationPlanProvider(item.ownerId))
            ..invalidate(amortizationPlansProvider());
        }
      }
      return outcome;
    } on AppException catch (exception, stackTrace) {
      logUiActionException(
        _logger,
        'Transaction detail action',
        exception,
        stackTrace,
      );
      return UiActionOutcome.failure(UiError.fromException(exception));
    } on Exception catch (exception, stackTrace) {
      _logger.severe(
        'Transaction detail action failed unexpectedly.',
        exception,
        stackTrace,
      );
      return const UiActionOutcome.failure(UiError.unknown());
    } finally {
      _setSubmitting(false);
    }
  }

  void _setSubmitting(bool submitting) {
    final loaded = state.asData?.value;
    if (loaded is TransactionDetailLoaded) {
      state = AsyncData(loaded.copyWith(submitting: submitting));
    }
  }

  void _invalidateInstallmentAfterRefundChange(TransactionReadModel detail) {
    final ownerType = detail.ownership?.ownerType;
    final contractId = detail.ownership?.ownerId;
    if (detail.businessPurpose != BusinessPurpose.refund ||
        ownerType != installmentOwnerType ||
        contractId == null) {
      return;
    }
    ref
      ..invalidate(installmentProvider(contractId))
      ..invalidate(installmentDetailProvider(contractId))
      ..invalidate(installmentRepricingProvider(contractId))
      ..invalidate(installmentInterestAdjustmentProvider(contractId))
      ..invalidate(installmentActivitiesProvider(contractId))
      ..invalidate(installmentMetricsProvider(contractId));
  }
}

String? _receivableAccountId(
  TransactionReadModel detail,
  AccountLookup accountLookup,
) {
  return detail.accountOf(TransactionRole.receivable);
}

List<AccountAmountAllocation> _defaultGapExpenseAllocations(
  TransactionReadModel detail,
  Money actualReceivedAmount,
) {
  final outstanding = detail.advanceSummary?.outstanding;
  if (outstanding == null) return const [];
  final shortfall = outstanding - actualReceivedAmount;
  final remaining =
      detail.refundSummary?.remainingCategoryAllocations ?? const [];
  if (shortfall.minorUnits <= 0 || remaining.length != 1) return const [];
  return [remaining.single.copyWith(amount: shortfall)];
}
