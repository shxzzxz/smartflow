import 'package:smartflow/feature/shared/view_model/input_currency.dart';
import '../../shared/provider/book_providers.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/provider.dart';
import '../../../application/ledger/ledger_command_api.dart';
import '../../../application/ledger/ledger_query_api.dart' as ledger_query;
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/patch/patch.dart';
import '../../../core/text/text_normalizer.dart';
import '../../../domain/ledger/valobj/ledger_error_code.dart';
import '../../../shared/account_profile/account_profile_kind.dart';
import '../../../shared/account_profile/account_selection_purpose.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/provider/tag_providers.dart';
import '../../shared/view_model/action_guard.dart';
import '../../shared/view_model/tag_selection.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

part 'repayment_form_view_model.g.dart';

final _logger = Logger('feature.credit.repayment_form');

@riverpod
class RepaymentFormViewModel extends _$RepaymentFormViewModel {
  BookingRateViewModelProvider _ratesFor(
    Currency currency, [
    BookingRates? historicalRates,
  ]) => bookingRateViewModelProvider(
    scope: ('liability-repayment', args),
    currency: currency,
    historicalRates: historicalRates,
  );

  BookingRateViewModelProvider get bookingRateProvider => _ratesFor(
    state.requireValue.currency,
    state.requireValue.historicalRates,
  );

  @override
  Future<RepaymentFormState> build(RepaymentFormArgs args) async {
    final liabilityAccounts = _payableAccounts(
      await ref.watch(
        accountsForSelectionPurposeProvider(
          AccountSelectionPurpose.repaymentTarget,
        ).future,
      ),
    );
    final repaymentSourceAccounts = await ref.watch(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ).future,
    );
    // 创建标签会刷新词表，只同步选项，保留用户已填写的还款信息。
    ref.listen(tagListProvider, (_, next) {
      if (next case AsyncData(:final value)) {
        _update((current) => current.copyWith(tags: value));
      }
    });
    final tags = await ref.read(tagListProvider.future);
    final editTagIds = args.editTransactionId == null
        ? const <String>{}
        : await ref.watch(
            transactionTagIdsProvider(args.editTransactionId!).future,
          );

    final editTransactionId = args.editTransactionId;
    if (editTransactionId == null) {
      final requestedAccountId = args.liabilityAccountId;
      if (requestedAccountId != null &&
          !liabilityAccounts.any(
            (account) => account.id == requestedAccountId,
          )) {
        return RepaymentFormState.notEditable(
          liabilityAccounts: liabilityAccounts,
          repaymentSourceAccounts: repaymentSourceAccounts,
        );
      }
      final liabilityAccountId = _selectedId(
        requestedAccountId,
        liabilityAccounts,
      );
      final repaymentAccounts = _repaymentAccounts(
        repaymentSourceAccounts,
        liabilityAccountId,
        liabilityAccounts,
      );
      if (liabilityAccountId != null) {
        ref.watch(
          _ratesFor(
            _accountById(
              liabilityAccounts,
              liabilityAccountId,
            )!.balance.currency,
          ).notifier,
        );
      }
      return RepaymentFormState.loaded(
        liabilityAccounts: liabilityAccounts,
        repaymentSourceAccounts: repaymentSourceAccounts,
        liabilityAccountId: liabilityAccountId,
        paidFromAccountId: _selectedId(null, repaymentAccounts),
        tags: tags,
        occurredAt: DateTime.now(),
      );
    }

    final detail = await ref.watch(
      transactionDetailProvider(editTransactionId).future,
    );
    if (detail == null) {
      return RepaymentFormState.notFound(
        liabilityAccounts: liabilityAccounts,
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }
    final view = _repaymentEditView(
      detail,
      liabilityAccounts: liabilityAccounts,
      repaymentSourceAccounts: repaymentSourceAccounts,
    );
    if (view == null) {
      return RepaymentFormState.notEditable(
        liabilityAccounts: liabilityAccounts,
        repaymentSourceAccounts: repaymentSourceAccounts,
      );
    }
    ref.watch(_ratesFor(view.principal.currency, detail.bookingRates).notifier);
    return RepaymentFormState.loaded(
      historicalRates: detail.bookingRates,
      liabilityAccounts: liabilityAccounts,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: view.principal.format(),
      interestText: _positiveText(view.interest),
      feeText: _positiveText(view.fee),
      discountText: _positiveText(view.discount),
      noteText: view.note ?? '',
      liabilityAccountId: view.liabilityAccountId,
      paidFromAccountId: view.paidFromAccountId,
      tags: tags,
      selectedTagIds: editTagIds,
      occurredAt: view.occurredAt,
    );
  }

  void setOccurredAt(DateTime value) =>
      _update((state) => state.copyWith(occurredAt: value));

  void setLiabilityAccountId(String? value) => _update((current) {
    final repaymentAccounts = _repaymentAccounts(
      current.repaymentSourceAccounts,
      value,
      current.liabilityAccounts,
    );
    return current.copyWith(
      liabilityAccountId: value,
      paidFromAccountId: _selectedId(
        current.paidFromAccountId,
        repaymentAccounts,
      ),
    );
  });

  void setPaidFromAccountId(String? value) =>
      _update((state) => state.copyWith(paidFromAccountId: value));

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

  void setTagIds(Set<String> value) {
    _update((state) => state.copyWith(selectedTagIds: value));
  }

  RepaymentBalanceConfirmation? balanceCrossingConfirmation(
    String principalText,
  ) {
    final current = state.asData?.value;
    if (current == null || !current.isLoaded) return null;
    final liabilityAccount = _accountById(
      current.liabilityAccounts,
      current.liabilityAccountId,
    );
    final currency = liabilityAccount?.balance.currency ?? defaultInputCurrency;
    final principal = Money.tryParse(principalText.trim(), currency: currency);
    if (principal == null) return null;
    final originalPrincipal = args.editTransactionId == null
        ? Money.zero(currency)
        : Money.tryParse(current.principalText, currency: currency) ??
              Money.zero(currency);
    final reducibleBalance =
        (liabilityAccount?.balance ?? Money.zero(currency)) + originalPrincipal;
    if (principal.minorUnits <= reducibleBalance.minorUnits) return null;
    return const RepaymentBalanceConfirmation(
      title: '还款将超过当前欠款',
      message: '提交后该负债账户余额将小于 0，是否继续？',
    );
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
      return _invalidCommand('还款表单尚未加载');
    }
    final liabilityAccount = _accountById(
      current.liabilityAccounts,
      current.liabilityAccountId,
    );
    final currency = liabilityAccount?.balance.currency ?? defaultInputCurrency;
    final bookingRates = ref.read(bookingRateProvider).bookingRates;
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
    final liabilityAccountId = _selectedId(
      current.liabilityAccountId,
      current.liabilityAccounts,
    );
    if (liabilityAccountId == null) return _invalidCommand('请选择债务账户');
    final repaymentAccounts = _repaymentAccounts(
      current.repaymentSourceAccounts,
      liabilityAccountId,
      current.liabilityAccounts,
    );
    final paidFromAccountId = _selectedId(
      current.paidFromAccountId,
      repaymentAccounts,
    );
    if (paidFromAccountId == null) return _invalidCommand('请选择还款账户');
    final editTransactionId = args.editTransactionId;
    if (bookingRates == null) {
      return _invalidCommand('请补充 ${currency.code} 入账汇率');
    }

    _update((state) => state.copyWith(submitting: true));
    try {
      return await guardSubmit(
        _logger,
        'Liability repayment form submit',
        () async {
          final note = trimToNull(noteText);
          final resultTransactionId = editTransactionId == null
              ? (await ref
                        .read(transactionPostingAppServiceProvider)
                        .createRepayment(
                          CreateRepaymentCommand(
                            bookingRates: bookingRates,
                            bookId:
                                (await ref
                                        .read(
                                          bookSelectionViewModelProvider
                                              .notifier,
                                        )
                                        .snapshot())
                                    .currentBook
                                    .id,
                            principal: principal,
                            interest: _positiveOrNull(interest),
                            fee: _positiveOrNull(fee),
                            discount: _positiveOrNull(discount),
                            liabilityAccountId: liabilityAccountId,
                            paidFromAccountId: paidFromAccountId,
                            occurredAt: current.occurredAt,
                            note: note,
                            tagIds: current.selectedTagIds,
                          ),
                        ))
                    .transactionId
              : (await ref
                        .read(transactionEditAppServiceProvider)
                        .editRepayment(
                          EditRepaymentCommand(
                            bookingRates: bookingRates,
                            transactionId: editTransactionId,
                            principal: principal,
                            interest: Patch<Money?>.set(
                              _positiveOrNull(interest),
                            ),
                            fee: Patch<Money?>.set(_positiveOrNull(fee)),
                            discount: Patch<Money?>.set(
                              _positiveOrNull(discount),
                            ),
                            liabilityAccountId: liabilityAccountId,
                            paidFromAccountId: paidFromAccountId,
                            occurredAt: current.occurredAt,
                            note: note == null
                                ? const Patch<String?>.clear()
                                : Patch<String?>.set(note),
                            tagIds: current.selectedTagIds,
                          ),
                        ))
                    .transactionId;
          _invalidateAfterSubmit(
            transactionId: editTransactionId,
            newTransactionId: resultTransactionId,
          );
        },
      );
    } finally {
      _update((state) => state.copyWith(submitting: false));
    }
  }

  void _invalidateAfterSubmit({
    required String? transactionId,
    required String newTransactionId,
  }) {
    ref.invalidate(accountsByIdProvider);
    ref.invalidate(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentTarget,
      ),
    );
    ref.invalidate(
      accountsForSelectionPurposeProvider(
        AccountSelectionPurpose.repaymentSource,
      ),
    );
    if (transactionId != null) {
      ref.invalidate(transactionDetailProvider(transactionId));
    }
    ref.invalidate(transactionDetailProvider(newTransactionId));
  }

  void _update(RepaymentFormState Function(RepaymentFormState) update) {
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

class RepaymentFormArgs {
  const RepaymentFormArgs({this.liabilityAccountId, this.editTransactionId});

  final String? liabilityAccountId;
  final String? editTransactionId;

  @override
  bool operator ==(Object other) {
    return other is RepaymentFormArgs &&
        other.liabilityAccountId == liabilityAccountId &&
        other.editTransactionId == editTransactionId;
  }

  @override
  int get hashCode => Object.hash(liabilityAccountId, editTransactionId);
}

class RepaymentBalanceConfirmation {
  const RepaymentBalanceConfirmation({
    required this.title,
    required this.message,
  });

  final String title;
  final String message;
}

enum RepaymentFormLoadStatus { loaded, notFound, notEditable }

class RepaymentFormState {
  const RepaymentFormState({
    required this.status,
    required this.liabilityAccounts,
    required this.repaymentSourceAccounts,
    required this.principalText,
    required this.interestText,
    required this.feeText,
    required this.discountText,
    required this.noteText,
    required this.occurredAt,
    required this.submitting,
    this.liabilityAccountId,
    this.paidFromAccountId,
    this.tags = const [],
    this.selectedTagIds = const {},
    this.historicalRates,
  });

  factory RepaymentFormState.loaded({
    required List<Account> liabilityAccounts,
    required List<Account> repaymentSourceAccounts,
    required DateTime occurredAt,
    String principalText = '',
    String interestText = '',
    String feeText = '',
    String discountText = '',
    String noteText = '',
    String? liabilityAccountId,
    String? paidFromAccountId,
    List<TagView> tags = const [],
    Set<String> selectedTagIds = const {},
    BookingRates? historicalRates,
  }) {
    return RepaymentFormState(
      status: RepaymentFormLoadStatus.loaded,
      liabilityAccounts: liabilityAccounts,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: principalText,
      interestText: interestText,
      feeText: feeText,
      discountText: discountText,
      noteText: noteText,
      occurredAt: occurredAt,
      submitting: false,
      liabilityAccountId: liabilityAccountId,
      paidFromAccountId: paidFromAccountId,
      tags: tags,
      selectedTagIds: selectedTagIds,
      historicalRates: historicalRates,
    );
  }

  factory RepaymentFormState.notFound({
    required List<Account> liabilityAccounts,
    required List<Account> repaymentSourceAccounts,
  }) {
    return RepaymentFormState.loaded(
      liabilityAccounts: liabilityAccounts,
      repaymentSourceAccounts: repaymentSourceAccounts,
      occurredAt: DateTime.now(),
    ).copyWith(status: RepaymentFormLoadStatus.notFound);
  }

  factory RepaymentFormState.notEditable({
    required List<Account> liabilityAccounts,
    required List<Account> repaymentSourceAccounts,
  }) {
    return RepaymentFormState.loaded(
      liabilityAccounts: liabilityAccounts,
      repaymentSourceAccounts: repaymentSourceAccounts,
      occurredAt: DateTime.now(),
    ).copyWith(status: RepaymentFormLoadStatus.notEditable);
  }

  final RepaymentFormLoadStatus status;
  final List<Account> liabilityAccounts;
  final List<Account> repaymentSourceAccounts;
  final String principalText;
  final String interestText;
  final String feeText;
  final String discountText;
  final String noteText;
  final DateTime occurredAt;
  final String? liabilityAccountId;
  final String? paidFromAccountId;
  final bool submitting;
  final List<TagView> tags;
  final Set<String> selectedTagIds;
  final BookingRates? historicalRates;

  bool get isLoaded => status == RepaymentFormLoadStatus.loaded;

  List<Account> get repaymentAccounts {
    return _repaymentAccounts(
      repaymentSourceAccounts,
      liabilityAccountId,
      liabilityAccounts,
    );
  }

  Currency get currency =>
      _accountById(liabilityAccounts, liabilityAccountId)?.balance.currency ??
      defaultInputCurrency;

  RepaymentFormState copyWith({
    RepaymentFormLoadStatus? status,
    String? principalText,
    String? interestText,
    String? feeText,
    String? discountText,
    String? noteText,
    DateTime? occurredAt,
    Object? liabilityAccountId = _sentinel,
    Object? paidFromAccountId = _sentinel,
    bool? submitting,
    List<TagView>? tags,
    Set<String>? selectedTagIds,
  }) {
    return RepaymentFormState(
      status: status ?? this.status,
      liabilityAccounts: liabilityAccounts,
      repaymentSourceAccounts: repaymentSourceAccounts,
      principalText: principalText ?? this.principalText,
      interestText: interestText ?? this.interestText,
      feeText: feeText ?? this.feeText,
      discountText: discountText ?? this.discountText,
      noteText: noteText ?? this.noteText,
      occurredAt: occurredAt ?? this.occurredAt,
      liabilityAccountId: liabilityAccountId == _sentinel
          ? this.liabilityAccountId
          : liabilityAccountId as String?,
      paidFromAccountId: paidFromAccountId == _sentinel
          ? this.paidFromAccountId
          : paidFromAccountId as String?,
      submitting: submitting ?? this.submitting,
      tags: tags ?? this.tags,
      selectedTagIds: selectedTagIds ?? this.selectedTagIds,
      historicalRates: historicalRates,
    );
  }
}

List<Account> _repaymentAccounts(
  List<Account> accounts,
  String? liabilityId,
  List<Account> liabilityAccounts,
) {
  final currency = _accountById(
    liabilityAccounts,
    liabilityId,
  )?.balance.currency;
  if (currency == null) return const [];
  return accounts
      .where(
        (account) =>
            account.id != liabilityId && account.balance.currency == currency,
      )
      .toList();
}

List<Account> _payableAccounts(List<Account> accounts) {
  return List.unmodifiable(
    accounts.where(
      (account) => account.profileKey == AccountProfileKind.payable.key,
    ),
  );
}

_RepaymentEditView? _repaymentEditView(
  ledger_query.TransactionReadModel detail, {
  required List<Account> liabilityAccounts,
  required List<Account> repaymentSourceAccounts,
}) {
  if (detail.businessPurpose != ledger_query.BusinessPurpose.debtRepayment ||
      detail.ownership != null) {
    return null;
  }
  final liabilityLines = detail
      .linesOf(ledger_query.TransactionRole.liability)
      .toList();
  final settlementLines = detail
      .linesOf(ledger_query.TransactionRole.settlementOut)
      .toList();
  if (liabilityLines.length != 1 || settlementLines.length != 1) return null;

  final liabilityAccountId = liabilityLines.single.accountId;
  final paidFromAccountId = settlementLines.single.accountId;
  if (liabilityAccountId == null || paidFromAccountId == null) return null;
  final liability = _accountById(liabilityAccounts, liabilityAccountId);
  final source = _accountById(repaymentSourceAccounts, paidFromAccountId);
  if (liability == null ||
      source == null ||
      liability.balance.currency != source.balance.currency) {
    return null;
  }

  return _RepaymentEditView(
    principal: detail.amountOf(ledger_query.TransactionRole.liability),
    interest: detail.amountOf(ledger_query.TransactionRole.interest),
    fee: detail.amountOf(ledger_query.TransactionRole.fee),
    discount: detail.amountOf(ledger_query.TransactionRole.discount),
    liabilityAccountId: liabilityAccountId,
    paidFromAccountId: paidFromAccountId,
    occurredAt: detail.occurredAt,
    note: detail.note,
  );
}

String? _selectedId(String? id, List<Account> accounts) {
  if (id != null && accounts.any((account) => account.id == id)) return id;
  return accounts.isEmpty ? null : accounts.first.id;
}

Account? _accountById(List<Account> accounts, String? id) {
  if (id == null) return null;
  for (final account in accounts) {
    if (account.id == id) return account;
  }
  return null;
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

String _positiveText(Money value) {
  return value.minorUnits > 0 ? value.format() : '';
}

Money? _positiveOrNull(Money value) {
  return value.minorUnits > 0 ? value : null;
}

class _RepaymentEditView {
  const _RepaymentEditView({
    required this.principal,
    required this.interest,
    required this.fee,
    required this.discount,
    required this.liabilityAccountId,
    required this.paidFromAccountId,
    required this.occurredAt,
    required this.note,
  });

  final Money principal;
  final Money interest;
  final Money fee;
  final Money discount;
  final String liabilityAccountId;
  final String paidFromAccountId;
  final DateTime occurredAt;
  final String? note;
}

const Object _sentinel = Object();
