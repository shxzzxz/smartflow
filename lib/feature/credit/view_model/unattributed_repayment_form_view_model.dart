import 'package:smartflow/feature/shared/view_model/input_currency.dart';
import '../../shared/provider/book_providers.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/provider.dart';
import '../../../application/credit/credit_command_api.dart' as credit;
import '../../../application/credit/credit_query_api.dart' as credit_query;
import '../../../application/ledger/ledger_query_api.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/text/text_normalizer.dart';
import '../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../shared/account_profile/account_selection_purpose.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../provider/credit_account_query_providers.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

part 'unattributed_repayment_form_view_model.g.dart';

final _logger = Logger('feature.credit.unattributed_repayment_form');

@riverpod
class UnattributedRepaymentFormViewModel
    extends _$UnattributedRepaymentFormViewModel {
  BookingRateViewModelProvider _ratesFor(Currency currency) =>
      bookingRateViewModelProvider(
        scope: ('unattributed-repayment', accountId),
        currency: currency,
      );

  BookingRateViewModelProvider bookingRatesFor(
    UnattributedRepaymentFormState form,
  ) => _ratesFor(form.currency);

  @override
  Future<UnattributedRepaymentFormState> build(String accountId) async {
    final overview = await ref.watch(
      creditAccountOverviewProvider(accountId).future,
    );
    final repaymentSourceAccounts = await ref.watch(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ).future,
    );

    if (overview == null) {
      return UnattributedRepaymentFormState.notFound(
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }
    if (overview.buckets.unattributedDebt.minorUnits <= 0) {
      return UnattributedRepaymentFormState.noDebt(
        overview: overview,
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }
    ref.watch(_ratesFor(overview.liabilityBalance.currency).notifier);

    final repaymentAccounts = _repaymentAccounts(
      repaymentSourceAccounts,
      accountId,
      overview.liabilityBalance.currency,
    );
    return UnattributedRepaymentFormState.loaded(
      overview: overview,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: overview.buckets.unattributedDebt.format(),
      occurredAt: DateTime.now(),
      paidFromAccountId: _selectedId(null, repaymentAccounts),
    );
  }

  void setOccurredAt(DateTime value) =>
      _update((state) => state.copyWith(occurredAt: value));

  void setPaidFromAccountId(String? value) =>
      _update((state) => state.copyWith(paidFromAccountId: value));

  Future<SubmitOutcome> submit({
    required String principalText,
    required String interestText,
    required String feeText,
    required String discountText,
    required String noteText,
  }) async {
    final current = state.asData?.value;
    if (current == null || !current.isLoaded || current.overview == null) {
      return _invalidCommand('未归属还款表单尚未加载');
    }
    final currency = current.currency;
    final bookingRates = ref.read(bookingRatesFor(current)).bookingRates;
    final principal = _parsePositiveMoney(principalText, currency);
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
    if (principal.minorUnits >
        current.overview!.buckets.unattributedDebt.minorUnits) {
      return _invalidCommand('还款本金不能超过未归属欠款');
    }

    final paidFromAccountId = _selectedId(
      current.paidFromAccountId,
      current.repaymentAccounts,
    );
    if (paidFromAccountId == null) {
      return _invalidCommand('请选择还款账户');
    }
    if (bookingRates == null) {
      return _invalidCommand('请补充 ${currency.code} 入账汇率');
    }

    _update((state) => state.copyWith(submitting: true));
    try {
      return await guardSubmit(
        _logger,
        'Unattributed repayment form submit',
        () async {
          await ref
              .read(accountRepaymentAppServiceProvider)
              .createAccountRepayment(
                credit.CreateUnattributedRepaymentCommand(
                  accountId: accountId,
                  amount: credit.RepaymentAmountDto(
                    principal: principal,
                    interest: interest,
                    fee: fee,
                    discount: discount,
                  ),
                  transactionInfo: credit.RepaymentTransactionInfo(
                    bookingRates: bookingRates,
                    bookId:
                        (await ref
                                .read(bookSelectionViewModelProvider.notifier)
                                .snapshot())
                            .currentBook
                            .id,
                    paidFromAccountId: paidFromAccountId,
                    occurredAt: current.occurredAt,
                  ),
                  note: trimToNull(noteText),
                ),
              );
          _invalidateAfterSubmit(accountId);
        },
      );
    } finally {
      _update((state) => state.copyWith(submitting: false));
    }
  }

  void _invalidateAfterSubmit(String accountId) {
    ref.invalidate(creditAccountOverviewProvider(accountId));
    ref.invalidate(accountsByIdProvider);
    ref.invalidate(transactionFeedProvider(settlementAccountId: accountId));
    ref.invalidate(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ),
    );
  }

  void _update(
    UnattributedRepaymentFormState Function(UnattributedRepaymentFormState)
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

enum UnattributedRepaymentFormLoadStatus { loaded, notFound, noDebt }

class UnattributedRepaymentFormState {
  const UnattributedRepaymentFormState({
    required this.status,
    required this.repaymentSourceAccounts,
    required this.principalText,
    required this.interestText,
    required this.feeText,
    required this.discountText,
    required this.noteText,
    required this.occurredAt,
    required this.submitting,
    this.overview,
    this.paidFromAccountId,
  });

  factory UnattributedRepaymentFormState.loaded({
    required credit_query.CreditAccountOverviewReadModel overview,
    required List<Account> repaymentSourceAccounts,
    required DateTime occurredAt,
    String principalText = '',
    String interestText = '',
    String feeText = '',
    String discountText = '',
    String noteText = '',
    String? paidFromAccountId,
  }) {
    return UnattributedRepaymentFormState(
      status: UnattributedRepaymentFormLoadStatus.loaded,
      overview: overview,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: principalText,
      interestText: interestText,
      feeText: feeText,
      discountText: discountText,
      noteText: noteText,
      occurredAt: occurredAt,
      paidFromAccountId: paidFromAccountId,
      submitting: false,
    );
  }

  factory UnattributedRepaymentFormState.notFound({
    required List<Account> repaymentSourceAccounts,
  }) {
    return UnattributedRepaymentFormState(
      status: UnattributedRepaymentFormLoadStatus.notFound,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: '',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
      occurredAt: DateTime.now(),
      submitting: false,
    );
  }

  factory UnattributedRepaymentFormState.noDebt({
    required credit_query.CreditAccountOverviewReadModel overview,
    required List<Account> repaymentSourceAccounts,
  }) {
    return UnattributedRepaymentFormState(
      status: UnattributedRepaymentFormLoadStatus.noDebt,
      overview: overview,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: '',
      interestText: '',
      feeText: '',
      discountText: '',
      noteText: '',
      occurredAt: DateTime.now(),
      submitting: false,
    );
  }

  final UnattributedRepaymentFormLoadStatus status;
  final credit_query.CreditAccountOverviewReadModel? overview;
  final List<Account> repaymentSourceAccounts;
  final String principalText;
  final String interestText;
  final String feeText;
  final String discountText;
  final String noteText;
  final DateTime occurredAt;
  final String? paidFromAccountId;
  final bool submitting;

  bool get isLoaded => status == UnattributedRepaymentFormLoadStatus.loaded;

  List<Account> get repaymentAccounts {
    return _repaymentAccounts(
      repaymentSourceAccounts,
      overview?.creditAccount.accountId,
      currency,
    );
  }

  Currency get currency =>
      overview?.liabilityBalance.currency ?? defaultInputCurrency;

  UnattributedRepaymentFormState copyWith({
    String? principalText,
    String? interestText,
    String? feeText,
    String? discountText,
    String? noteText,
    DateTime? occurredAt,
    Object? paidFromAccountId = _sentinel,
    bool? submitting,
  }) {
    return UnattributedRepaymentFormState(
      status: status,
      overview: overview,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: principalText ?? this.principalText,
      interestText: interestText ?? this.interestText,
      feeText: feeText ?? this.feeText,
      discountText: discountText ?? this.discountText,
      noteText: noteText ?? this.noteText,
      occurredAt: occurredAt ?? this.occurredAt,
      paidFromAccountId: paidFromAccountId == _sentinel
          ? this.paidFromAccountId
          : paidFromAccountId as String?,
      submitting: submitting ?? this.submitting,
    );
  }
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

Money? _parsePositiveMoney(String value, Currency currency) {
  final money = Money.tryParse(value, currency: currency);
  return money != null && money.minorUnits > 0 ? money : null;
}

Money? _parseOptionalNonNegativeMoney(String value, Currency currency) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return Money.zero(currency);
  final money = Money.tryParse(trimmed, currency: currency);
  return money != null && money.minorUnits >= 0 ? money : null;
}

const Object _sentinel = Object();
