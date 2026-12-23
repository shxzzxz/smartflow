import 'package:smartflow/feature/shared/view_model/input_currency.dart';
import '../../shared/provider/book_providers.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/provider.dart';
import '../../../application/credit/credit_command_api.dart';
import '../../../application/credit/credit_query_api.dart';
import '../../../application/ledger/ledger_command_api.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/text/text_normalizer.dart';
import '../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../shared/account_profile/account_selection_purpose.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../provider/installment_query_providers.dart';
import '../provider/credit_account_query_providers.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

part 'installment_repayment_form_view_model.g.dart';

final _logger = Logger('feature.credit.installment_repayment_form');

@riverpod
class InstallmentRepaymentFormViewModel
    extends _$InstallmentRepaymentFormViewModel {
  BookingRateViewModelProvider _ratesFor(Currency currency) =>
      bookingRateViewModelProvider(
        scope: ('installment-repayment', args),
        currency: currency,
      );

  BookingRateViewModelProvider bookingRatesFor(
    InstallmentRepaymentFormState form,
  ) => _ratesFor(form.currency);

  @override
  Future<InstallmentRepaymentFormState> build(
    InstallmentRepaymentFormArgs args,
  ) async {
    final contract = await ref.watch(
      installmentProvider(args.contractId).future,
    );
    final accounts = await ref.watch(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ).future,
    );

    if (contract == null) {
      return InstallmentRepaymentFormState.notFound(accounts: accounts);
    }
    ref.watch(_ratesFor(contract.principal.currency).notifier);
    final repaymentAccounts = accounts
        .where(
          (account) => account.balance.currency == contract.principal.currency,
        )
        .toList();

    final paidFromAccountId =
        contract.disbursementAccountId != null &&
            repaymentAccounts.any((a) => a.id == contract.disbursementAccountId)
        ? contract.disbursementAccountId
        : (repaymentAccounts.isEmpty ? null : repaymentAccounts.first.id);

    return InstallmentRepaymentFormState.loaded(
      contract: contract,
      accounts: repaymentAccounts,
      principalText: formatMoney(
        contract.repaymentProgress.remainingPrincipal,
        style: MoneyFormatStyle.plain,
      ),
      occurredAt: DateTime.now(),
      paidFromAccountId: paidFromAccountId,
    );
  }

  void setOccurredAt(DateTime value) =>
      _update((state) => state.copyWith(occurredAt: value));

  void setPaidFromAccountId(String? value) =>
      _update((state) => state.copyWith(paidFromAccountId: value));

  void setCreateTransaction(bool value) =>
      _update((state) => state.copyWith(createTransaction: value));

  Future<SubmitOutcome> submit({
    required String principalText,
    required String interestText,
    required String feeText,
    required String discountText,
    required String noteText,
  }) async {
    final current = state.asData?.value;
    if (current == null || !current.isLoaded || current.contract == null) {
      return _invalidCommand('分期还款表单尚未加载');
    }
    final currency = current.currency;
    final bookingRates = ref.read(bookingRatesFor(current)).bookingRates;
    final principal = _parseNonNegativeMoney(principalText, currency);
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
        ? _selectedId(current.paidFromAccountId, current.accounts)
        : null;
    if (current.createTransaction && paidFromAccountId == null) {
      return _invalidCommand('请选择还款账户');
    }
    if (current.createTransaction && bookingRates == null) {
      return _invalidCommand('请补充 ${currency.code} 入账汇率');
    }

    _update((state) => state.copyWith(submitting: true));
    try {
      return await guardSubmit(
        _logger,
        'Installment repayment form submit',
        () async {
          final service = ref.read(installmentPrepaymentAppServiceProvider);
          await service.createContractPrepaymentRepayment(
            CreateContractPrepaymentRepaymentCommand(
              contractId: current.contract!.id,
              amount: RepaymentAmountDto(
                principal: principal,
                interest: interest,
                fee: fee,
                discount: discount,
              ),
              transactionInfo: paidFromAccountId == null
                  ? null
                  : RepaymentTransactionInfo(
                      bookingRates: bookingRates!,
                      bookId:
                          (await ref
                                  .read(bookSelectionViewModelProvider.notifier)
                                  .snapshot())
                              .currentBook
                              .id,
                      paidFromAccountId: paidFromAccountId,
                      occurredAt: current.occurredAt,
                    ),
              repaymentDate: paidFromAccountId == null
                  ? current.occurredAt
                  : null,
              note: trimToNull(noteText),
            ),
          );
          _invalidate(current.contract!);
        },
      );
    } finally {
      _update((state) => state.copyWith(submitting: false));
    }
  }

  void _invalidate(InstallmentDTO contract) {
    ref.invalidate(installmentProvider(contract.id));
    ref.invalidate(installmentDetailProvider(contract.id));
    ref.invalidate(installmentRepricingProvider(contract.id));
    ref.invalidate(installmentInterestAdjustmentProvider(contract.id));
    ref.invalidate(installmentActivitiesProvider(contract.id));
    ref.invalidate(installmentsByAccountProvider(contract.liabilityAccountId));
    ref.invalidate(creditAccountOverviewProvider(contract.liabilityAccountId));
    ref.invalidate(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ),
    );
  }

  void _update(
    InstallmentRepaymentFormState Function(InstallmentRepaymentFormState)
    update,
  ) {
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

class InstallmentRepaymentFormArgs {
  const InstallmentRepaymentFormArgs({required this.contractId});

  final String contractId;

  @override
  bool operator ==(Object other) {
    return other is InstallmentRepaymentFormArgs &&
        other.contractId == contractId;
  }

  @override
  int get hashCode => contractId.hashCode;
}

enum InstallmentRepaymentFormStatus { loaded, notFound }

class InstallmentRepaymentFormState {
  const InstallmentRepaymentFormState({
    required this.status,
    required this.accounts,
    required this.principalText,
    required this.interestText,
    required this.feeText,
    required this.discountText,
    required this.noteText,
    required this.occurredAt,
    required this.createTransaction,
    required this.submitting,
    this.contract,
    this.paidFromAccountId,
  });

  factory InstallmentRepaymentFormState.loaded({
    required InstallmentDTO contract,
    required List<Account> accounts,
    required DateTime occurredAt,
    String principalText = '',
    String interestText = '',
    String feeText = '',
    String discountText = '',
    String noteText = '',
    String? paidFromAccountId,
  }) {
    return InstallmentRepaymentFormState(
      status: InstallmentRepaymentFormStatus.loaded,
      contract: contract,
      accounts: accounts,
      principalText: principalText,
      interestText: interestText,
      feeText: feeText,
      discountText: discountText,
      noteText: noteText,
      occurredAt: occurredAt,
      paidFromAccountId: paidFromAccountId,
      createTransaction: true,
      submitting: false,
    );
  }

  factory InstallmentRepaymentFormState.notFound({
    required List<Account> accounts,
  }) {
    return InstallmentRepaymentFormState(
      status: InstallmentRepaymentFormStatus.notFound,
      accounts: accounts,
      principalText: '',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
      occurredAt: DateTime.now(),
      createTransaction: true,
      submitting: false,
    );
  }

  final InstallmentRepaymentFormStatus status;
  final InstallmentDTO? contract;
  final List<Account> accounts;
  final String principalText;
  final String interestText;
  final String feeText;
  final String discountText;
  final String noteText;
  final DateTime occurredAt;
  final String? paidFromAccountId;
  final bool createTransaction;
  final bool submitting;

  bool get isLoaded => status == InstallmentRepaymentFormStatus.loaded;

  Currency get currency => contract?.principal.currency ?? defaultInputCurrency;

  InstallmentRepaymentFormState copyWith({
    InstallmentRepaymentFormStatus? status,
    Object? contract = _sentinel,
    String? principalText,
    String? interestText,
    String? feeText,
    String? discountText,
    String? noteText,
    DateTime? occurredAt,
    Object? paidFromAccountId = _sentinel,
    bool? createTransaction,
    bool? submitting,
  }) {
    return InstallmentRepaymentFormState(
      status: status ?? this.status,
      contract: contract == _sentinel
          ? this.contract
          : contract as InstallmentDTO?,
      accounts: accounts,
      principalText: principalText ?? this.principalText,
      interestText: interestText ?? this.interestText,
      feeText: feeText ?? this.feeText,
      discountText: discountText ?? this.discountText,
      noteText: noteText ?? this.noteText,
      occurredAt: occurredAt ?? this.occurredAt,
      paidFromAccountId: paidFromAccountId == _sentinel
          ? this.paidFromAccountId
          : paidFromAccountId as String?,
      createTransaction: createTransaction ?? this.createTransaction,
      submitting: submitting ?? this.submitting,
    );
  }
}

String? _selectedId(String? id, List<Account> accounts) {
  if (id != null && accounts.any((account) => account.id == id)) return id;
  return accounts.isEmpty ? null : accounts.first.id;
}

Money? _parseNonNegativeMoney(String value, Currency currency) {
  final money = Money.tryParse(value, currency: currency);
  return money != null && money.minorUnits >= 0 ? money : null;
}

Money? _parseOptionalNonNegativeMoney(String value, Currency currency) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return Money.zero(currency);
  final money = Money.tryParse(trimmed, currency: currency);
  return money != null && money.minorUnits >= 0 ? money : null;
}

const Object _sentinel = Object();
