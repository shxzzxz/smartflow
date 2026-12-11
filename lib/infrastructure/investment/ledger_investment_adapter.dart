import '../../application/ledger/ledger_command_api.dart';
import '../../application/analytics/analytics_command_api.dart';
import '../../application/ledger/ledger_query_api.dart'
    show AccountQueryService, BookQueryService;
import '../../core/error/app_exception.dart';
import '../../core/money/booking_rates.dart';
import '../../core/money/currency.dart';
import '../../core/money/money.dart';
import '../../domain/investment/valobj/investment_ledger_facts.dart';
import '../../domain/investment/valobj/investment_error_code.dart';
import '../../domain/investment/valobj/investment_posting.dart';
import '../../domain/investment/port/investment_ledger_port.dart';
import '../../shared/account_profile/account_profile_kind.dart';

class LedgerInvestmentAdapter implements InvestmentLedgerPort {
  const LedgerInvestmentAdapter({
    required this.accounts,
    required this.books,
    required this.accountCommands,
    required this.posting,
    required this.editing,
    required this.assetAccounts,
  });
  final AccountQueryService accounts;
  final BookQueryService books;
  final AccountAppService accountCommands;
  final TransactionPostingAppService posting;
  final TransactionEditAppService editing;
  final AssetViewAccountAppService assetAccounts;

  @override
  Future<String> createAccount(
    String platformName,
    Currency currency,
    Money openingCash,
    BookingRates rates,
  ) async => assetAccounts.createAccount(
    CreateAssetViewAccountCommand(
      viewId: AssetView.defaultId,
      groupId: null,
      account: AssetViewAccountDraft(
        transactionBookId: Book.dailyId,
        bookingRates: rates,
        name: '$platformName ${currency.code}',
        profile: AccountProfileKind.investment,
        iconKey: 'investment-account',
        openingBalance: openingCash,
      ),
    ),
  );

  @override
  Future<void> setArchived(String id, bool archived) => archived
      ? accountCommands.archiveAccount(ArchiveAccountCommand(id: id))
      : accountCommands.restoreAccount(RestoreAccountCommand(id: id));

  @override
  Future<InvestmentLedgerFacts> settlementFacts({
    required String bookId,
    required String accountId,
    String? externalAccountId,
  }) async {
    final account = await accounts.findAccountById(accountId);
    final external = externalAccountId == null
        ? null
        : await accounts.findAccountById(externalAccountId);
    return InvestmentLedgerFacts(
      bookExists: await books.findBook(bookId) != null,
      account: account == null ? null : _accountFacts(account),
      externalAccount: external == null ? null : _accountFacts(external),
    );
  }

  InvestmentLedgerAccount _accountFacts(Account account) =>
      InvestmentLedgerAccount(
        id: account.id,
        currency: account.balance.currency,
        investmentSettlement:
            !account.isArchived &&
            account.type == AccountType.asset &&
            account.subtype == AccountSubtype.investment,
        fundSettlement: accountMatchesUsage(account, AccountUsage.fund),
      );

  @override
  Future<String> post(InvestmentPosting p) async {
    final a = p.activity;
    final owner = TransactionOwnership(ownerType: 'investment', ownerId: a.id);
    if (p.kind == InvestmentPostingKind.opening) {
      return (await posting.adjustBalanceBy(
        AdjustBalanceByCommand(
          accountId: p.accountId,
          delta: p.amount,
          bookingRates: a.rates,
          bookId: a.bookId,
          occurredAt: a.occurredAt,
          ownership: owner,
          note: a.note,
        ),
      )).transactionId;
    }
    if (p.kind == InvestmentPostingKind.transferIn ||
        p.kind == InvestmentPostingKind.transferOut) {
      final s = a.settlement!;
      final inward = p.kind == InvestmentPostingKind.transferIn;
      return (await posting.createTransfer(
        CreateTransferCommand(
          bookingRates: s.rates,
          bookId: a.bookId,
          amount: inward ? s.externalAmount : s.platformAmount,
          incomingAmount: inward ? s.platformAmount : s.externalAmount,
          outgoingAllocations: singleAllocation(
            accountId: inward ? s.accountId : p.accountId,
            amount: inward ? s.externalAmount : s.platformAmount,
          ),
          incomingAllocations: singleAllocation(
            accountId: inward ? p.accountId : s.accountId,
            amount: inward ? s.platformAmount : s.externalAmount,
          ),
          occurredAt: a.occurredAt,
          ownership: owner,
          note: a.note,
        ),
      )).transactionId;
    }
    final key = switch (p.kind) {
      InvestmentPostingKind.gain => SystemKey.capitalGain,
      InvestmentPostingKind.loss => SystemKey.capitalLoss,
      InvestmentPostingKind.dividend => SystemKey.investmentDividend,
      _ => SystemKey.investmentExpense,
    };
    final categories = await accounts.findAccounts({
      AccountType.income,
      AccountType.expense,
    });
    final category = categories.where((c) => c.systemKey == key).firstOrNull;
    if (category == null) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    final categoriesAllocation = singleAllocation(
      accountId: category.id,
      amount: p.amount,
    );
    final settlementAllocation = singleAllocation(
      accountId: p.accountId,
      amount: p.amount,
    );
    final result =
        p.kind == InvestmentPostingKind.gain ||
            p.kind == InvestmentPostingKind.dividend
        ? await posting.createIncome(
            CreateIncomeCommand(
              categoryAllocations: categoriesAllocation,
              settlementAllocations: settlementAllocation,
              amount: p.amount,
              bookingRates: a.rates,
              bookId: a.bookId,
              occurredAt: a.occurredAt,
              ownership: owner,
              note: a.note,
            ),
          )
        : await posting.createExpense(
            CreateExpenseCommand(
              categoryAllocations: categoriesAllocation,
              settlementAllocations: settlementAllocation,
              amount: p.amount,
              bookingRates: a.rates,
              bookId: a.bookId,
              occurredAt: a.occurredAt,
              ownership: owner,
              note: a.note,
            ),
          );
    return result.transactionId;
  }

  @override
  Future<void> delete(String transactionId) => editing.deleteTransaction(
    DeleteTransactionCommand(transactionId: transactionId),
  );
}
