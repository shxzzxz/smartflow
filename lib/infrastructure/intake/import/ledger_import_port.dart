import 'package:smartflow/core/money/currency.dart';
import '../../../application/ledger/account/command/account_app_service.dart';
import '../../../application/ledger/account/command/account_command.dart';
import '../../../application/ledger/account/query/account_query_service.dart';
import '../../../application/ledger/category/command/category_app_service.dart';
import '../../../application/ledger/category/command/category_command.dart';
import '../../../application/ledger/transaction/command/transaction_command.dart';
import '../../../application/ledger/transaction/command/transaction_edit_app_service.dart';
import '../../../application/ledger/transaction/command/transaction_posting_app_service.dart';
import '../../../application/ledger/transaction/query/transaction_query_service.dart';
import '../../../application/orchestration/orchestration_command_api.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';
import '../../../application/credit/account/command/credit_account_app_service.dart';
import '../../../application/credit/account/command/credit_account_command.dart';
import '../../../domain/intake/import/port/import_ledger_port.dart';
import '../../../domain/intake/import/import_models.dart';
import '../../../domain/ledger/entity/account.dart';
import '../../../domain/ledger/port/system_account_resolver.dart';
import '../../../domain/ledger/valobj/account_amount_allocation.dart';
import '../../../domain/ledger/valobj/ledger_enum.dart';
import '../../../domain/credit/valobj/credit_account_enums.dart';
import '../../../shared/account_profile/account_profile_kind.dart';

class LedgerImportPort implements ImportLedgerPort {
  const LedgerImportPort({
    required this.baseCurrency,
    required TransactionPostingAppService posting,
    required TransactionEditAppService editing,
    required TransactionQueryService transactions,
    required AccountQueryService accounts,
    required AccountAppService accountCommands,
    required CategoryAppService categoryCommands,
    required SystemAccountResolver systemAccounts,
    CreditAccountAppService? creditAccounts,
    AdvanceOrchestrationAppService? advances,
  }) : _posting = posting,
       _editing = editing,
       _transactions = transactions,
       _accounts = accounts,
       _accountCommands = accountCommands,
       _categoryCommands = categoryCommands,
       _systemAccounts = systemAccounts,
       _creditAccounts = creditAccounts,
       _advances = advances;

  final Currency baseCurrency;

  final TransactionPostingAppService _posting;
  final TransactionEditAppService _editing;
  final TransactionQueryService _transactions;
  final AccountQueryService _accounts;
  final AccountAppService _accountCommands;
  final CategoryAppService _categoryCommands;
  final SystemAccountResolver _systemAccounts;
  final CreditAccountAppService? _creditAccounts;
  final AdvanceOrchestrationAppService? _advances;

  @override
  Future<List<ImportLedgerTarget>> listTargets() async {
    final accounts = await _accounts
        .watchAccounts(AccountType.values.toSet())
        .first;
    final byId = {for (final account in accounts) account.id: account};
    return [
      for (final account in accounts)
        _target(account, parentName: _parentPath(account, byId)),
    ];
  }

  @override
  Future<ImportLedgerTarget?> findTarget(String targetId) async {
    final account = await _accounts.findAccountById(targetId);
    if (account == null) return null;
    final all = await _accounts.watchAccounts(AccountType.values.toSet()).first;
    final byId = {for (final item in all) item.id: item};
    return _target(account, parentName: _parentPath(account, byId));
  }

  @override
  Future<String> createTarget(ImportLedgerTargetCreation creation) async {
    return switch (creation.descriptor) {
      ImportTargetDescriptor.fundAccount =>
        (await _accountCommands.createAccount(
          CreateAccountCommand(
            bookingRates: BookingRates.baseOnly(baseCurrency),
            name: creation.name,
            type: AccountType.asset,
            subtype: AccountSubtype.fund,
            profileKey: AccountProfileKind.fund.key,
            openingBalance: Money.zero(creation.currency),
          ),
        )).id,
      ImportTargetDescriptor.advanceAccount =>
        (await _accountCommands.createAccount(
          CreateAccountCommand(
            bookingRates: BookingRates.baseOnly(baseCurrency),
            name: creation.name,
            type: AccountType.asset,
            subtype: AccountSubtype.receivable,
            profileKey: AccountProfileKind.reimbursement.key,
            openingBalance: Money.zero(creation.currency),
          ),
        )).id,
      ImportTargetDescriptor.receivableAccount =>
        (await _accountCommands.createAccount(
          CreateAccountCommand(
            bookingRates: BookingRates.baseOnly(baseCurrency),
            name: creation.name,
            type: AccountType.asset,
            subtype: AccountSubtype.receivable,
            profileKey: AccountProfileKind.receivable.key,
            openingBalance: Money.zero(creation.currency),
          ),
        )).id,
      ImportTargetDescriptor.prepaidExpenseAccount =>
        (await _accountCommands.createAccount(
          CreateAccountCommand(
            bookingRates: BookingRates.baseOnly(baseCurrency),
            name: creation.name,
            type: AccountType.asset,
            subtype: AccountSubtype.prepaidExpense,
            profileKey: AccountProfileKind.prepaidExpense.key,
            openingBalance: Money.zero(creation.currency),
          ),
        )).id,
      ImportTargetDescriptor.payableAccount =>
        (await _accountCommands.createAccount(
          CreateAccountCommand(
            bookingRates: BookingRates.baseOnly(baseCurrency),
            name: creation.name,
            type: AccountType.liability,
            subtype: AccountSubtype.payable,
            profileKey: AccountProfileKind.payable.key,
            openingBalance: Money.zero(creation.currency),
          ),
        )).id,
      ImportTargetDescriptor.deferredIncomeAccount =>
        (await _accountCommands.createAccount(
          CreateAccountCommand(
            bookingRates: BookingRates.baseOnly(baseCurrency),
            name: creation.name,
            type: AccountType.liability,
            subtype: AccountSubtype.deferredIncome,
            profileKey: AccountProfileKind.deferredIncome.key,
            openingBalance: Money.zero(creation.currency),
          ),
        )).id,
      ImportTargetDescriptor.creditAccount => _createCreditTarget(
        creation,
        CreditLiabilityAccountKind.credit,
      ),
      ImportTargetDescriptor.loanAccount => _createCreditTarget(
        creation,
        CreditLiabilityAccountKind.loan,
      ),
      ImportTargetDescriptor.incomeCategory =>
        (await _categoryCommands.createCategory(
          CreateCategoryCommand(
            name: creation.name,
            type: AccountType.income,
            parentId: creation.parentTargetId,
          ),
        )).id,
      ImportTargetDescriptor.expenseCategory =>
        (await _categoryCommands.createCategory(
          CreateCategoryCommand(
            name: creation.name,
            type: AccountType.expense,
            parentId: creation.parentTargetId,
          ),
        )).id,
      ImportTargetDescriptor.ghostAccount ||
      ImportTargetDescriptor.unsupported => throw ArgumentError.value(
        creation.descriptor,
        'creation.descriptor',
        'The requested mapping target cannot be created.',
      ),
    };
  }

  @override
  Future<String> resolveGhostAccountId() =>
      _systemAccounts.resolveGhostAccount();

  @override
  Future<String> createExpense({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String paidFromAccountId,
    required String expenseCategoryId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
    bool isExcludedFromStats = false,
    bool isExcludedFromBudget = false,
  }) async {
    final result = await _posting.createExpense(
      CreateExpenseCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        categoryAllocations: singleAllocation(
          accountId: expenseCategoryId,
          amount: amount,
        ),
        settlementAllocations: singleAllocation(
          accountId: paidFromAccountId,
          amount: amount,
        ),
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
        isExcludedFromStats: isExcludedFromStats,
        isExcludedFromBudget: isExcludedFromBudget,
        sourceKind: SourceKind.import,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> createIncome({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String receiveAccountId,
    required String incomeCategoryId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
    bool isExcludedFromStats = false,
    bool isExcludedFromBudget = false,
  }) async {
    final result = await _posting.createIncome(
      CreateIncomeCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        categoryAllocations: singleAllocation(
          accountId: incomeCategoryId,
          amount: amount,
        ),
        settlementAllocations: singleAllocation(
          accountId: receiveAccountId,
          amount: amount,
        ),
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
        isExcludedFromStats: isExcludedFromStats,
        isExcludedFromBudget: isExcludedFromBudget,
        sourceKind: SourceKind.import,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> createTransfer({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String fromAccountId,
    required String toAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    Money? feeAmount,
    String? note,
  }) async {
    final result = await _posting.createTransfer(
      CreateTransferCommand.simple(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        fromAccountId: fromAccountId,
        toAccountId: toAccountId,
        occurredAt: occurredAt,
        postedAt: postedAt,
        feeAmount: feeAmount,
        note: note,
        sourceKind: SourceKind.import,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> createRefund({
    String? bookId,
    required BookingRates bookingRates,
    required String topLevelTransactionId,
    required Money amount,
    required String refundToAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final parent = await _transactions.findTransactionDetail(
      topLevelTransactionId,
    );
    if (parent?.ownership?.ownerType == orchestrationAdvanceOwnerType) {
      final advances = _advances;
      if (advances == null) {
        throw StateError('Advance orchestration is not configured for import.');
      }
      final available =
          parent!.refundSummary?.remainingCategoryAllocations ?? const [];
      final categories = patchAllocations(current: available, total: amount);
      return advances.createRefund(
        CreateAdvanceRefundWorkflowCommand(
          bookingRates: bookingRates,
          bookId: bookId,
          parentTransactionId: topLevelTransactionId,
          amount: amount,
          categoryAllocations: categories,
          settlementAllocations: singleAllocation(
            accountId: refundToAccountId,
            amount: amount,
          ),
          occurredAt: occurredAt,
          postedAt: postedAt,
          note: note,
        ),
      );
    }
    final result = await _posting.createRefund(
      CreateRefundCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        parentTransactionId: topLevelTransactionId,
        categoryAllocations: const [],
        settlementAllocations: singleAllocation(
          accountId: refundToAccountId,
          amount: amount,
        ),
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> createAdvance({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String receivableAccountId,
    required String paidFromAccountId,
    required String expenseCategoryId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
    bool isExcludedFromStats = false,
    bool isExcludedFromBudget = false,
  }) async {
    final advances = _advances;
    if (advances == null) {
      throw StateError('Advance orchestration is not configured for import.');
    }
    return advances.createAdvance(
      CreateAdvanceWorkflowCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        scenario: AdvanceScenario.reimbursement,
        trackingMode: AdvanceTrackingMode.itemized,
        aaPeopleCount: 2,
        receivableAccountId: receivableAccountId,
        categoryAllocations: singleAllocation(
          accountId: expenseCategoryId,
          amount: amount,
        ),
        settlementAllocations: singleAllocation(
          accountId: paidFromAccountId,
          amount: amount,
        ),
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
        isExcludedFromStats: isExcludedFromStats,
        isExcludedFromBudget: isExcludedFromBudget,
        sourceKind: SourceKind.import,
      ),
    );
  }

  @override
  Future<String> createAdvanceCollection({
    String? bookId,
    required BookingRates bookingRates,
    required String topLevelTransactionId,
    required Money amount,
    required String receivableAccountId,
    required String receiveAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final advances = _advances;
    if (advances == null) {
      throw StateError('Advance orchestration is not configured for import.');
    }
    return advances.createCollection(
      CreateAdvanceCollectionWorkflowCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        advanceTransactionId: topLevelTransactionId,
        receivableAccountId: receivableAccountId,
        settlementAllocations: singleAllocation(
          accountId: receiveAccountId,
          amount: amount,
        ),
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
      ),
    );
  }

  @override
  Future<String> settleAdvance({
    String? bookId,
    required BookingRates bookingRates,
    required String topLevelTransactionId,
    required Money actualReceivedAmount,
    required String receivableAccountId,
    required String receiveAccountId,
    String? gapExpenseCategoryId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final gapExpenseAllocations = await _importGapExpenseAllocations(
      topLevelTransactionId: topLevelTransactionId,
      actualReceivedAmount: actualReceivedAmount,
      categoryId: gapExpenseCategoryId,
    );
    final advances = _advances;
    if (advances == null) {
      throw StateError('Advance orchestration is not configured for import.');
    }
    return advances.createSettlement(
      CreateAdvanceSettlementWorkflowCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        actualReceivedAmount: actualReceivedAmount,
        advanceTransactionId: topLevelTransactionId,
        receivableAccountId: receivableAccountId,
        settlementAllocations: singleAllocation(
          accountId: receiveAccountId,
          amount: actualReceivedAmount,
        ),
        gapExpenseAllocations: gapExpenseAllocations,
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
      ),
    );
  }

  Future<List<AccountAmountAllocation>> _importGapExpenseAllocations({
    required String topLevelTransactionId,
    required Money actualReceivedAmount,
    required String? categoryId,
  }) async {
    if (categoryId == null) return const [];
    final detail = await _transactions.findTransactionDetail(
      topLevelTransactionId,
    );
    final outstanding = detail?.advanceSummary?.outstanding;
    if (outstanding == null) return const [];
    final shortfall = outstanding - actualReceivedAmount;
    if (shortfall.minorUnits <= 0) return const [];
    return singleAllocation(accountId: categoryId, amount: shortfall);
  }

  @override
  Future<String> createRepayment({
    String? bookId,
    required BookingRates bookingRates,
    required Money principal,
    required String liabilityAccountId,
    required String paidFromAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    Money? interest,
    Money? fee,
    Money? discount,
    String? note,
  }) async {
    final result = await _posting.createRepayment(
      CreateRepaymentCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        principal: principal,
        liabilityAccountId: liabilityAccountId,
        paidFromAccountId: paidFromAccountId,
        occurredAt: occurredAt,
        postedAt: postedAt,
        interest: interest,
        fee: fee,
        discount: discount,
        note: note,
        sourceKind: SourceKind.import,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> createInterestExpense({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String paidFromAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final categoryId = await _systemAccounts.resolveInterestExpense();
    return createExpense(
      bookId: bookId,
      bookingRates: bookingRates,
      amount: amount,
      paidFromAccountId: paidFromAccountId,
      expenseCategoryId: categoryId,
      occurredAt: occurredAt,
      postedAt: postedAt,
      note: note,
    );
  }

  @override
  Future<String> createBorrowing({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String liabilityAccountId,
    required String receiveAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final result = await _posting.createBorrowing(
      CreateBorrowingCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        amount: amount,
        liabilityAccountId: liabilityAccountId,
        receiveAccountId: receiveAccountId,
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
        sourceKind: SourceKind.import,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<String> createLending({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String receivableAccountId,
    required String paidFromAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final result = await (_posting as ReceivableTransactionPostingAppService)
        .createLending(
          CreateLendingCommand(
            bookingRates: bookingRates,
            bookId: bookId,
            amount: amount,
            receivableAccountId: receivableAccountId,
            paidFromAccountId: paidFromAccountId,
            occurredAt: occurredAt,
            postedAt: postedAt,
            note: note,
          ),
        );
    return result.transactionId;
  }

  @override
  Future<String> createReceivableCollection({
    String? bookId,
    required BookingRates bookingRates,
    required Money principal,
    required String receivableAccountId,
    required String receiveAccountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    Money? interest,
    String? note,
  }) async {
    final result = await (_posting as ReceivableTransactionPostingAppService)
        .createReceivableCollection(
          CreateReceivableCollectionCommand(
            bookingRates: bookingRates,
            bookId: bookId,
            principal: principal,
            interest: interest ?? Money.zero(principal.currency),
            receivableAccountId: receivableAccountId,
            receiveAccountId: receiveAccountId,
            occurredAt: occurredAt,
            postedAt: postedAt,
            note: note,
          ),
        );
    return result.transactionId;
  }

  @override
  Future<String> createOpeningBalance({
    String? bookId,
    required BookingRates bookingRates,
    required Money amount,
    required String accountId,
    required DateTime occurredAt,
    required DateTime postedAt,
    String? note,
  }) async {
    final result = await _posting.createOpeningBalance(
      CreateOpeningBalanceCommand(
        bookingRates: bookingRates,
        bookId: bookId,
        accountId: accountId,
        amount: amount,
        occurredAt: occurredAt,
        postedAt: postedAt,
        note: note,
        sourceKind: SourceKind.import,
      ),
    );
    return result.transactionId;
  }

  @override
  Future<bool> transactionExists(String topLevelTransactionId) async {
    final transaction = await _transactions.findTransactionById(
      topLevelTransactionId,
    );
    return transaction != null && transaction.parentTransactionId == null;
  }

  @override
  Future<void> deleteTopLevelTransaction(String topLevelTransactionId) {
    return _editing.deleteTransaction(
      DeleteTransactionCommand(transactionId: topLevelTransactionId),
    );
  }

  ImportLedgerTarget _target(Account account, {String? parentName}) {
    return ImportLedgerTarget(
      id: account.id,
      name: account.name,
      displayPath: parentName == null
          ? account.name
          : '$parentName / ${account.name}',
      isArchived: account.isArchived,
      descriptor: _descriptorForAccount(account),
      currency: account.balance.currency,
      iconKey: account.iconKey,
      parentId: account.parentId,
    );
  }

  Future<String> _createCreditTarget(
    ImportLedgerTargetCreation creation,
    CreditLiabilityAccountKind kind,
  ) async {
    final creditAccounts = _creditAccounts;
    if (creditAccounts == null) {
      throw StateError(
        'Credit account application is not configured for import.',
      );
    }
    final snapshot = await creditAccounts.createAccount(
      CreateCreditLiabilityAccountCommand(
        bookingRates: BookingRates.baseOnly(baseCurrency),
        name: creation.name,
        kind: kind,
        billingDay: kind == CreditLiabilityAccountKind.credit
            ? creation.billingDay
            : null,
        repaymentDay: kind == CreditLiabilityAccountKind.credit
            ? creation.repaymentDay
            : null,
        billingDayToNext: creation.billingDayToNext,
        openingBalance: Money.zero(creation.currency),
      ),
    );
    return snapshot.id;
  }

  String? _parentPath(Account account, Map<String, Account> byId) {
    final parts = <String>[];
    var parentId = account.parentId;
    while (parentId != null) {
      final parent = byId[parentId];
      if (parent == null) break;
      parts.insert(0, parent.name);
      parentId = parent.parentId;
    }
    return parts.isEmpty ? null : parts.join(' / ');
  }

  ImportTargetDescriptor _descriptorForAccount(Account account) {
    final profile = AccountProfileKind.fromKey(account.profileKey);
    if (profile != null) {
      return switch (profile) {
        AccountProfileKind.investment => ImportTargetDescriptor.unsupported,
        AccountProfileKind.fund => ImportTargetDescriptor.fundAccount,
        AccountProfileKind.reimbursement =>
          ImportTargetDescriptor.advanceAccount,
        AccountProfileKind.receivable =>
          ImportTargetDescriptor.receivableAccount,
        AccountProfileKind.prepaidExpense =>
          ImportTargetDescriptor.prepaidExpenseAccount,
        AccountProfileKind.payable => ImportTargetDescriptor.payableAccount,
        AccountProfileKind.deferredIncome =>
          ImportTargetDescriptor.deferredIncomeAccount,
        AccountProfileKind.credit => ImportTargetDescriptor.creditAccount,
        AccountProfileKind.loan => ImportTargetDescriptor.loanAccount,
      };
    }
    return switch ((account.type, account.subtype, account.systemKey)) {
      (_, _, SystemKey.ghostAccount) => ImportTargetDescriptor.ghostAccount,
      (AccountType.asset, AccountSubtype.receivable, _) =>
        ImportTargetDescriptor.receivableAccount,
      (AccountType.asset, _, _) => ImportTargetDescriptor.fundAccount,
      // AccountType.liability alone does not identify a credit card versus a
      // loan.  The import mapping must rely on an explicit account profile.
      (AccountType.liability, _, _) => ImportTargetDescriptor.unsupported,
      (AccountType.income, _, _) => ImportTargetDescriptor.incomeCategory,
      (AccountType.expense, _, _) => ImportTargetDescriptor.expenseCategory,
      _ => ImportTargetDescriptor.unsupported,
    };
  }
}
