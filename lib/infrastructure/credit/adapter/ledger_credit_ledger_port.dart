import 'package:smartflow/application/ledger/ledger_command_api.dart'
    as ledger_command;
import 'package:smartflow/application/ledger/ledger_query_api.dart'
    as ledger_query;
import 'package:smartflow/domain/credit/port/credit_ledger_port.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/patch/patch.dart';

class LedgerCreditLedgerPort implements CreditLedgerPort {
  const LedgerCreditLedgerPort({
    required ledger_query.AccountQueryService accountQueryService,
    required ledger_command.TransactionPostingAppService postingService,
    required ledger_command.TransactionEditAppService editService,
    required ledger_command.TransactionUpdateAppService updateService,
    required ledger_query.TransactionQueryService transactionQueryService,
  }) : _accountQueryService = accountQueryService,
       _postingService = postingService,
       _editService = editService,
       _updateService = updateService,
       _transactionQueryService = transactionQueryService;

  final ledger_query.AccountQueryService _accountQueryService;
  final ledger_command.TransactionPostingAppService _postingService;
  final ledger_command.TransactionEditAppService _editService;
  final ledger_command.TransactionUpdateAppService _updateService;
  final ledger_query.TransactionQueryService _transactionQueryService;

  @override
  Future<CreditLedgerAccountSnapshot?> findAccount(String accountId) async {
    final account = await _accountQueryService.findAccountById(accountId);
    if (account == null) return null;
    return CreditLedgerAccountSnapshot(
      id: account.id,
      balance: account.balance,
      isArchived: account.isArchived,
      kind: switch (account.type) {
        ledger_query.AccountType.asset => CreditLedgerAccountKind.asset,
        ledger_query.AccountType.liability => CreditLedgerAccountKind.liability,
        ledger_query.AccountType.equity ||
        ledger_query.AccountType.income ||
        ledger_query.AccountType.expense => CreditLedgerAccountKind.other,
      },
    );
  }

  @override
  Future<CreditLedgerPostedTransaction> postExpense(
    CreditLedgerPostExpenseCommand command,
  ) async {
    final result = await _postingService.createExpense(
      ledger_command.CreateExpenseCommand(
        bookingRates: command.bookingRates,
        bookId: command.bookId,
        amount: command.amount,
        categoryAllocations: [
          for (final allocation in command.categoryAllocations)
            ledger_command.AccountAmountAllocation(
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
        settlementAllocations: [
          for (final allocation in command.settlementAllocations)
            ledger_command.AccountAmountAllocation(
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
        occurredAt: command.occurredAt,
        postedAt: command.postedAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
        isExcludedFromStats: command.isExcludedFromStats,
        isExcludedFromBudget: command.isExcludedFromBudget,
        ownership: _ownership(command.ownership),
        tagIds: command.tagIds,
      ),
    );
    return _posted(result);
  }

  @override
  Future<CreditLedgerPostedTransaction> postRefund(
    CreditLedgerPostRefundCommand command,
  ) async {
    final result = await _postingService.createRefund(
      ledger_command.CreateRefundCommand(
        bookingRates: command.bookingRates,
        bookId: command.bookId,
        parentTransactionId: command.parentTransactionId,
        amount: command.amount,
        categoryAllocations: [
          for (final allocation in command.categoryAllocations)
            ledger_command.AccountAmountAllocation(
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
        settlementAllocations: [
          for (final allocation in command.settlementAllocations)
            ledger_command.AccountAmountAllocation(
              accountId: allocation.accountId,
              amount: allocation.amount,
            ),
        ],
        occurredAt: command.occurredAt,
        postedAt: command.postedAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
      ),
    );
    return _posted(result);
  }

  @override
  Future<CreditLedgerPostedTransaction> editRefund(
    CreditLedgerEditRefundCommand command,
  ) async {
    final result = await _editService.editRefund(
      ledger_command.EditRefundCommand(
        bookingRates: command.bookingRates,
        transactionId: command.transactionId,
        amount: command.amount,
        categoryAllocations: command.categoryAllocations == null
            ? null
            : [
                for (final allocation in command.categoryAllocations!)
                  ledger_command.AccountAmountAllocation(
                    accountId: allocation.accountId,
                    amount: allocation.amount,
                  ),
              ],
        settlementAllocations: command.settlementAllocations == null
            ? null
            : [
                for (final allocation in command.settlementAllocations!)
                  ledger_command.AccountAmountAllocation(
                    accountId: allocation.accountId,
                    amount: allocation.amount,
                  ),
              ],
        occurredAt: command.occurredAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
      ),
    );
    if (command.postedAt case final postedAt?) {
      await _updateService.updateBasicInfo(
        ledger_command.UpdateTransactionBasicInfoCommand(
          transactionId: command.transactionId,
          postedAt: postedAt,
        ),
      );
    }
    return _posted(result);
  }

  @override
  Future<CreditLedgerPostedTransaction> postRepayment(
    CreditLedgerPostRepaymentCommand command,
  ) async {
    final result = await _postingService.createRepayment(
      ledger_command.CreateRepaymentCommand(
        bookingRates: command.bookingRates,
        bookId: command.bookId,
        principal: command.amount.principal,
        interest: _positiveOrNull(command.amount.interest),
        fee: _positiveOrNull(command.amount.fee),
        discount: _positiveOrNull(command.amount.discount),
        liabilityAccountId: command.liabilityAccountId,
        paidFromAccountId: command.paidFromAccountId,
        occurredAt: command.occurredAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
        ownership: _ownership(command.ownership),
        tagIds: command.tagIds,
      ),
    );
    return _posted(result);
  }

  @override
  Future<CreditLedgerPostedTransaction> postBorrowing(
    CreditLedgerPostBorrowingCommand command,
  ) async {
    final result = await _postingService.createBorrowing(
      ledger_command.CreateBorrowingCommand(
        bookingRates: command.bookingRates,
        bookId: command.bookId,
        amount: command.amount,
        liabilityAccountId: command.liabilityAccountId,
        receiveAccountId: command.receiveAccountId,
        occurredAt: command.occurredAt,
        counterpartyId: command.counterpartyId,
        note: command.note,
        ownership: _ownership(command.ownership),
      ),
    );
    return _posted(result);
  }

  @override
  Future<CreditLedgerPostedTransaction> editRepayment(
    CreditLedgerEditRepaymentCommand command,
  ) async {
    final amount = command.amount;
    final result = await _editService.editRepayment(
      ledger_command.EditRepaymentCommand(
        bookingRates: command.bookingRates,
        transactionId: command.transactionId,
        principal: amount?.principal,
        interest: amount == null
            ? null
            : Patch<Money?>.set(_positiveOrNull(amount.interest)),
        fee: amount == null
            ? null
            : Patch<Money?>.set(_positiveOrNull(amount.fee)),
        discount: amount == null
            ? null
            : Patch<Money?>.set(_positiveOrNull(amount.discount)),
        liabilityAccountId: command.liabilityAccountId,
        paidFromAccountId: command.paidFromAccountId,
        occurredAt: command.occurredAt,
        note: command.note,
        tagIds: command.tagIds,
      ),
    );
    return _posted(result);
  }

  @override
  Future<void> editBorrowing(CreditLedgerEditBorrowingCommand command) {
    return _editService.editBorrowing(
      ledger_command.EditBorrowingCommand(
        transactionId: command.transactionId,
        receiveAccountId: command.receiveAccountId,
        occurredAt: command.occurredAt,
      ),
    );
  }

  @override
  Future<void> updateBasicInfo(CreditLedgerUpdateBasicInfoCommand command) {
    return _updateService.updateBasicInfo(
      ledger_command.UpdateTransactionBasicInfoCommand(
        transactionId: command.transactionId,
        occurredAt: command.occurredAt,
        note: command.note,
      ),
    );
  }

  @override
  Future<void> updateOwnership({
    required String transactionId,
    required CreditLedgerOwnership ownership,
  }) {
    return _updateService.updateOwnership(
      ledger_command.UpdateTransactionOwnershipCommand(
        transactionId: transactionId,
        ownership: _ownership(ownership)!,
      ),
    );
  }

  @override
  Future<void> deleteTransaction(String transactionId) {
    return _editService.deleteTransaction(
      ledger_command.DeleteTransactionCommand(transactionId: transactionId),
    );
  }

  @override
  Future<CreditLedgerTransactionSnapshot?> findParentTransaction(
    String transactionId,
  ) async {
    final detail = await _transactionQueryService.findParentTransactionDetail(
      transactionId,
    );
    if (detail == null) return null;
    return CreditLedgerTransactionSnapshot(
      transactionId: detail.id,
      occurredAt: detail.occurredAt,
      settlementInAccountId: detail.accountOf(
        ledger_query.TransactionRole.settlementIn,
      ),
      paidFromAccountId: detail.accountOf(
        ledger_query.TransactionRole.settlementOut,
      ),
      hasRefundChildren: detail.children.any(
        (child) => child.businessPurpose == ledger_query.BusinessPurpose.refund,
      ),
    );
  }

  @override
  Future<CreditLedgerRepaymentSnapshot?> findRepaymentTransaction(
    String transactionId,
  ) async {
    final detail = await _transactionQueryService.findTransactionDetail(
      transactionId,
    );
    if (detail == null) return null;

    final accountKinds = <String, CreditLedgerAccountKind>{};
    for (final line in detail.lines) {
      final accountId = line.accountId;
      if (accountId != null) {
        accountKinds[accountId] = await _accountKind(accountId);
      }
    }

    return CreditLedgerRepaymentSnapshot(
      transactionId: detail.id,
      isDebtRepayment:
          detail.businessPurpose == ledger_query.BusinessPurpose.debtRepayment,
      occurredAt: detail.occurredAt,
      ownerType: detail.ownership?.ownerType,
      note: detail.note,
      details: [
        for (final line in detail.lines)
          if (_repaymentDetailType(line.role) != null)
            CreditLedgerRepaymentDetail(
              type: _repaymentDetailType(line.role)!,
              amount: line.amount,
            ),
      ],
      entries: [
        for (final line in detail.lines)
          if (_repaymentEntryDirection(line.role) case final direction?)
            if (line.accountId case final accountId?)
              CreditLedgerRepaymentEntry(
                accountId: accountId,
                accountKind:
                    accountKinds[accountId] ?? CreditLedgerAccountKind.other,
                direction: direction,
              ),
      ],
    );
  }

  CreditLedgerPostedTransaction _posted(
    ledger_command.PostedTransactionResult result,
  ) {
    return CreditLedgerPostedTransaction(transactionId: result.transactionId);
  }

  ledger_command.TransactionOwnership? _ownership(
    CreditLedgerOwnership? ownership,
  ) {
    if (ownership == null) return null;
    return ledger_command.TransactionOwnership(
      ownerType: ownership.ownerType,
      ownerId: ownership.ownerId,
    );
  }

  Future<CreditLedgerAccountKind> _accountKind(String accountId) async {
    final account = await _accountQueryService.findAccountById(accountId);
    if (account == null) return CreditLedgerAccountKind.other;
    return switch (account.type) {
      ledger_query.AccountType.asset => CreditLedgerAccountKind.asset,
      ledger_query.AccountType.liability => CreditLedgerAccountKind.liability,
      ledger_query.AccountType.equity ||
      ledger_query.AccountType.income ||
      ledger_query.AccountType.expense => CreditLedgerAccountKind.other,
    };
  }

  /// 只在还款交易上调用,因此 liability / interest / fee 无需再按用途消歧。
  CreditLedgerRepaymentDetailType? _repaymentDetailType(
    ledger_query.TransactionRole role,
  ) {
    return switch (role) {
      ledger_query.TransactionRole.liability =>
        CreditLedgerRepaymentDetailType.principal,
      ledger_query.TransactionRole.interest =>
        CreditLedgerRepaymentDetailType.interest,
      ledger_query.TransactionRole.fee => CreditLedgerRepaymentDetailType.fee,
      ledger_query.TransactionRole.discount =>
        CreditLedgerRepaymentDetailType.discount,
      _ => null,
    };
  }

  Money? _positiveOrNull(Money value) {
    return value.minorUnits > 0 ? value : null;
  }

  CreditLedgerEntryDirection? _repaymentEntryDirection(
    ledger_query.TransactionRole role,
  ) {
    return switch (role) {
      ledger_query.TransactionRole.liability =>
        CreditLedgerEntryDirection.debit,
      ledger_query.TransactionRole.settlementOut =>
        CreditLedgerEntryDirection.credit,
      _ => null,
    };
  }
}
