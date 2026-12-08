import '../../shared/provider/book_providers.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/provider.dart';
import '../../../application/credit/credit_command_api.dart';
import '../../../application/credit/credit_query_api.dart';
import '../../../application/ledger/ledger_command_api.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/text/text_normalizer.dart';
import '../../../shared/account_profile/account_selection_purpose.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../provider/credit_account_query_providers.dart';
import '../provider/installment_query_providers.dart';
import 'installment_terms_draft.dart';
import 'loan_configuration_view_model.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

part 'installment_form_view_model.g.dart';

final _logger = Logger('feature.credit.installment_form');

@riverpod
class InstallmentFormViewModel extends _$InstallmentFormViewModel {
  BookingRateViewModelProvider _ratesFor(Currency currency) =>
      bookingRateViewModelProvider(
        scope: ('disbursement-installment', args),
        currency: currency,
      );

  BookingRateViewModelProvider get bookingRateProvider =>
      _ratesFor((state.requireValue as InstallmentFormLoaded).currency);

  @override
  Future<InstallmentFormState> build(InstallmentFormArgs args) async {
    final liabilityAccounts = await ref.watch(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentTarget,
      ).future,
    );
    final selectedFundAccounts = await ref.watch(
      accountsForSelectionPurposeProvider(AccountSelectionPurpose.fund).future,
    );
    final liability = _findAccount(liabilityAccounts, args.liabilityAccountId);
    if (liability == null) return const InstallmentFormNotFound();
    ref.watch(_ratesFor(liability.balance.currency).notifier);
    final fundAccounts = selectedFundAccounts
        .where(
          (account) => account.balance.currency == liability.balance.currency,
        )
        .toList();
    final now = DateTime.now();
    return InstallmentFormLoaded(
      liability: liability,
      fundAccounts: fundAccounts,
      borrowingAt: now,
      termsDraft: InstallmentTermsDraft.loan(now),
    );
  }

  Future<UiActionOutcome<List<InstallmentProductReadModel>>> loadProducts() =>
      guardUiAction(
        _logger,
        'Load installment products',
        () async => ref.read(installmentProductAppServiceProvider).list(),
      );

  void selectProduct(InstallmentProductReadModel product) => _updateLoaded(
    (s) => s.copyWith(
      termsDraft: InstallmentTermsDraft.product(
        product.stages,
        product.dayCount,
        product.rounding,
      ),
      productId: product.id,
      productName: product.name,
    ),
  );
  void setTermsDraft(InstallmentTermsDraft value) =>
      _updateLoaded((s) => s.copyWith(termsDraft: value));
  void applyConfiguration(InstallmentConfigurationDraft value) =>
      _updateLoaded((s) {
        final current = s.borrowingAt;
        final date = value.borrowingDate;
        return s.copyWith(
          borrowingAt: DateTime(
            date.year,
            date.month,
            date.day,
            current.hour,
            current.minute,
            current.second,
            current.millisecond,
            current.microsecond,
          ),
          termsDraft: value.terms,
          productId: value.productId,
          productName: value.productName,
        );
      });
  void setBorrowingAt(DateTime value) => _updateLoaded((s) {
    final stages = s.termsDraft.stages;
    final defaultFirst = IntervalRepaymentDates.addMonthsClamped(
      s.borrowingAt,
      1,
    );
    final first = stages.first;
    final next =
        stages.length == 1 &&
            !first.deferment &&
            first.firstDate == defaultFirst
        ? s.termsDraft.replace(
            first.copyWith(
              firstDate: IntervalRepaymentDates.addMonthsClamped(value, 1),
            ),
          )
        : s.termsDraft;
    return s.copyWith(borrowingAt: value, termsDraft: next);
  });
  void setDisbursementAccountId(String? value) =>
      _updateLoaded((s) => s.copyWith(disbursementAccountId: value));
  void setCreateDisbursementTransaction(bool value) =>
      _updateLoaded((s) => s.copyWith(createDisbursementTransaction: value));

  Future<UiActionOutcome<LoanCalculation>> preview(String principalText) =>
      guardUiAction(_logger, 'Preview loan stages', () async {
        final current = state.requireValue as InstallmentFormLoaded;
        final principal = _parsePositiveMoney(principalText, current.currency);
        if (principal == null) {
          throw BusinessException(
            CreditErrorCode.contractInvalidCommand,
            message: '请输入有效本金',
          );
        }
        return ref
            .read(loanCalculatorQueryProvider)
            .calculate(
              current.termsDraft
                  .contractTerms(currency: current.currency)
                  .planTerms(principal, current.borrowingAt),
            );
      });

  Future<UiActionOutcome<String>> submit({
    required String principalText,
    required String noteText,
    String nameText = '',
  }) async {
    final current = state.asData?.value;
    if (current is! InstallmentFormLoaded) return _invalidAction('分期表单尚未加载');
    final rateState = ref.read(bookingRateProvider);
    final bookingRates = rateState.bookingRates;
    final principal = _parsePositiveMoney(principalText, current.currency);
    if (principal == null) return _invalidAction('请输入有效本金');
    if (current.createDisbursementTransaction &&
        current.disbursementAccountId == null) {
      return _invalidAction('请选择放款入账账户');
    }
    if (current.createDisbursementTransaction && bookingRates == null) {
      return _invalidAction('请补充 ${current.currency.code} 入账汇率');
    }
    state = AsyncData(current.copyWith(submitting: true));
    try {
      return await guardUiAction(
        _logger,
        'Create staged installment',
        () async {
          final result = await ref
              .read(disbursementInstallmentAppServiceProvider)
              .create(
                CreateDisbursementInstallmentCommand(
                  bookingRates:
                      bookingRates ??
                      BookingRates.baseOnly(rateState.baseCurrency),
                  bookId:
                      (await ref
                              .read(bookSelectionViewModelProvider.notifier)
                              .snapshot())
                          .currentBook
                          .id,
                  liabilityAccountId: current.liability.id,
                  name: trimToNull(nameText),
                  disbursementAccountId: current.createDisbursementTransaction
                      ? current.disbursementAccountId
                      : null,
                  principal: principal,
                  borrowingAt: current.borrowingAt,
                  note: trimToNull(noteText),
                  stageTerms: current.termsDraft.contractTerms(
                    currency: current.currency,
                  ),
                ),
              );
          ref.invalidate(installmentsByAccountProvider(current.liability.id));
          ref.invalidate(creditAccountOverviewProvider(current.liability.id));
          return result.contractId;
        },
      );
    } finally {
      _updateLoaded((s) => s.copyWith(submitting: false));
    }
  }

  void _updateLoaded(
    InstallmentFormLoaded Function(InstallmentFormLoaded) update,
  ) {
    final current = state.asData?.value;
    if (current is InstallmentFormLoaded) state = AsyncData(update(current));
  }

  UiActionOutcome<String> _invalidAction(String message) =>
      UiActionOutcome.failure(
        UiError(
          code: CreditErrorCode.contractInvalidCommand.code,
          message: message,
        ),
      );
}

class InstallmentFormArgs {
  const InstallmentFormArgs({
    required this.liabilityAccountId,
    this.lockedInstallmentType,
  });

  final String liabilityAccountId;
  final InstallmentType? lockedInstallmentType;

  @override
  bool operator ==(Object other) {
    return other is InstallmentFormArgs &&
        other.liabilityAccountId == liabilityAccountId &&
        other.lockedInstallmentType == lockedInstallmentType;
  }

  @override
  int get hashCode => Object.hash(liabilityAccountId, lockedInstallmentType);
}

sealed class InstallmentFormState {
  const InstallmentFormState();
}

class InstallmentFormNotFound extends InstallmentFormState {
  const InstallmentFormNotFound();
}

class InstallmentFormLoaded extends InstallmentFormState {
  const InstallmentFormLoaded({
    required this.liability,
    required this.fundAccounts,
    required this.borrowingAt,
    required this.termsDraft,
    this.disbursementAccountId,
    this.productId,
    this.productName,
    this.createDisbursementTransaction = true,
    this.submitting = false,
  });
  final Account liability;
  final List<Account> fundAccounts;
  final DateTime borrowingAt;
  final InstallmentTermsDraft termsDraft;
  final String? disbursementAccountId, productId, productName;
  final bool createDisbursementTransaction, submitting;
  Currency get currency => liability.balance.currency;
  bool get isDisbursement => true;
  InstallmentFormLoaded copyWith({
    DateTime? borrowingAt,
    InstallmentTermsDraft? termsDraft,
    Object? disbursementAccountId = _sentinel,
    String? productId,
    String? productName,
    bool? createDisbursementTransaction,
    bool? submitting,
  }) => InstallmentFormLoaded(
    liability: liability,
    fundAccounts: fundAccounts,
    borrowingAt: borrowingAt ?? this.borrowingAt,
    termsDraft: termsDraft ?? this.termsDraft,
    disbursementAccountId: disbursementAccountId == _sentinel
        ? this.disbursementAccountId
        : disbursementAccountId as String?,
    productId: productId ?? this.productId,
    productName: productName ?? this.productName,
    createDisbursementTransaction:
        createDisbursementTransaction ?? this.createDisbursementTransaction,
    submitting: submitting ?? this.submitting,
  );
}

const _sentinel = Object();

Account? _findAccount(List<Account> accounts, String? id) {
  if (id == null) return null;
  for (final account in accounts) {
    if (account.id == id) return account;
  }
  return null;
}

Money? _parsePositiveMoney(String value, Currency currency) {
  final money = Money.tryParse(value, currency: currency);
  return money != null && money.minorUnits > 0 ? money : null;
}
