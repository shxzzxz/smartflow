import '../../../../helper/booking_context_fixtures.dart';
import '../../../../helper/fake_book_repository.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/application/ledger/ledger_query_port_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_account_query_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_entry_read_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_line_read_repository.dart';
import 'package:smartflow/application/orchestration/orchestration_command_api.dart';
import 'package:smartflow/infrastructure/orchestration/advance_ledger_port.dart';
import 'package:smartflow/infrastructure/orchestration/repository/drift_advance_case_repository.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/time/month_key.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_account_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_budget_query_source.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_ledger_metrics_source.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_posting_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_system_account_resolver.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_read_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_tag_repository.dart';

import '../../../../helper/sequential_id_generator.dart';
import '../../../../helper/test_app_database.dart';
import '../../../../helper/fake_counterparty_repository.dart';

void main() {
  late AppDatabase db;
  late DriftPostingRepository transactions;
  late TransactionPostingAppService posting;
  late TransactionEditAppService editing;
  late TransactionUpdateAppService updates;
  late DriftTransactionTagRepository tags;
  late DriftLedgerMetricsSource metrics;
  final date = DateTime(2026, 10, 17);
  final window = DateTimeWindow(
    from: DateTime(2026, 10),
    until: DateTime(2026, 11),
  );

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    for (final (id, type, subtype, profile) in [
      ('cash', AccountType.asset, AccountSubtype.fund, 'ledger.fund'),
      ('bank', AccountType.asset, AccountSubtype.fund, 'ledger.fund'),
      ('loan', AccountType.liability, AccountSubtype.loan, 'credit.loan'),
      (
        'receivable',
        AccountType.asset,
        AccountSubtype.receivable,
        'ledger.receivable',
      ),
      ('food', AccountType.expense, null, null),
    ]) {
      await db
          .into(db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: id,
              name: id,
              accountType: type,
              accountSubtype: Value(subtype),
              accountProfileKey: Value(profile),
            ),
          );
    }
    transactions = DriftPostingRepository(db, baseCurrency: Currency.cny);
    final accounts = DriftAccountRepository(db);
    tags = DriftTransactionTagRepository(db);
    await tags.insertTag(id: 'travel', name: '旅行');
    final writer = TransactionLedgerWriter(
      baseCurrency: Currency.cny,
      bookRepository: FakeBookRepository(),
      transactionRunner: DriftTransactionRunner(db),
      transactionRepository: transactions,
      transactionGroupRepository: transactions,
      accountRepository: accounts,
      transactionTagRepository: tags,
      counterpartyRepository: FakeCounterpartyRepository(),
    );
    final ids = SequentialIdGenerator(prefix: 'reporting');
    final systems = DriftSystemAccountResolver(db);
    posting = TransactionPostingAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: transactions,
      systemAccountResolver: systems,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    editing = TransactionEditAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: transactions,
      systemAccountResolver: systems,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    updates = TransactionUpdateAppServiceImpl(
      transactionRepository: transactions,
      transactionGroupRepository: transactions,
      ledgerWriter: writer,
    );
    metrics = DriftLedgerMetricsSource(db);
  });

  Future<void> expectReporting(
    int expense,
    int budget, {
    int income = 0,
  }) async {
    const types = {AccountType.income, AccountType.expense};
    final totals = await metrics.aggregateByAccountType(
      accountTypes: types,
      scope: TransactionScopeFilter.stats,
      window: window,
    );
    expect(totals[AccountType.expense] ?? 0, expense);
    expect(totals[AccountType.income] ?? 0, income);
    final categories = await metrics.aggregateByAccount(
      accountTypes: types,
      scope: TransactionScopeFilter.stats,
      window: window,
    );
    expect(
      categories
          .where((row) => row.accountType == AccountType.expense)
          .fold<int>(0, (sum, row) => sum + row.amountMinor),
      expense,
    );
    final daily = await metrics.aggregateByAccountTypeByDay(
      accountTypes: types,
      scope: TransactionScopeFilter.stats,
      window: window,
    );
    expect(
      daily.values.fold<int>(
        0,
        (sum, row) => sum + (row[AccountType.expense] ?? 0),
      ),
      expense,
    );
    final monthly = await metrics.aggregateByAccountTypeByMonth(
      accountTypes: types,
      scope: TransactionScopeFilter.stats,
      window: window,
    );
    expect(
      monthly.values.fold<int>(
        0,
        (sum, row) => sum + (row[AccountType.expense] ?? 0),
      ),
      expense,
    );
    final tagged = await metrics.aggregateByTag(
      accountTypes: types,
      scope: TransactionScopeFilter.stats,
      window: window,
    );
    expect(
      tagged
          .where((row) => row.accountType == AccountType.expense)
          .fold<int>(0, (sum, row) => sum + row.amountMinor),
      expense,
    );
    expect(
      tagged
          .where((row) => row.accountType == AccountType.income)
          .fold<int>(0, (sum, row) => sum + row.amountMinor),
      income,
    );
    final usage = await DriftBudgetQuerySource(
      db,
    ).watchMonth(MonthKey(year: 2026, month: 10)).first;
    expect(
      usage.dailyUsage.fold<int>(0, (sum, row) => sum + row.amountMinor),
      budget,
    );
  }

  for (final borrowing in [true, false]) {
    test(
      'foreign ${borrowing ? 'borrowing' : 'lending'} preserves and edits exact booking rates',
      () async {
        await (db.update(db.accounts)
              ..where((a) => a.id.isIn(['cash', 'loan', 'receivable'])))
            .write(const AccountsCompanion(currencyCode: Value('USD')));
        Money usd(String n) => Money.parse(n, currency: Currency.usd);
        BookingRates rates(String n) => BookingRates(Currency.cny, {
          Currency.usd: BookingRates.decodeRate(n),
        });
        final result = borrowing
            ? await posting.createBorrowing(
                CreateBorrowingCommand(
                  amount: usd('10'),
                  bookingRates: rates('7'),
                  liabilityAccountId: 'loan',
                  receiveAccountId: 'cash',
                  occurredAt: date,
                ),
              )
            : await (posting as ReceivableTransactionPostingAppService)
                  .createLending(
                    CreateLendingCommand(
                      amount: usd('10'),
                      bookingRates: rates('7'),
                      receivableAccountId: 'receivable',
                      paidFromAccountId: 'cash',
                      occurredAt: date,
                    ),
                  );
        final id = result.transactionId;
        expect(
          (await transactions.findCompleteById(id))!.baseAmount,
          Money.parse('70', currency: Currency.cny),
        );
        if (borrowing) {
          await editing.editBorrowing(
            EditBorrowingCommand(transactionId: id, amount: usd('12')),
          );
          await editing.editBorrowing(
            EditBorrowingCommand(transactionId: id, bookingRates: rates('8')),
          );
        } else {
          await (editing as ReceivableTransactionEditAppService).editLending(
            EditLendingCommand(transactionId: id, amount: usd('12')),
          );
          await (editing as ReceivableTransactionEditAppService).editLending(
            EditLendingCommand(transactionId: id, bookingRates: rates('8')),
          );
        }
        final changed = (await transactions.findCompleteById(id))!;
        expect(changed.primaryAmount, usd('12'));
        expect(changed.baseAmount, Money.parse('96', currency: Currency.cny));
        expect(
          changed.bookingRates.rateFor(Currency.usd),
          BookingRates.decodeRate('8'),
        );
        await editing.deleteTransaction(
          DeleteTransactionCommand(transactionId: id),
        );
        for (final account in await transactions.findAccountsByIds({
          'cash',
          'loan',
          'receivable',
        })) {
          expect(account.balance, Money.zero(Currency.usd));
        }
      },
    );
  }

  test(
    'full USD refund clears original limit but leaves signed base budget contribution',
    () async {
      final original = Money.parse('100', currency: Currency.usd);
      await (db.update(db.accounts)..where((r) => r.id.equals('cash'))).write(
        const AccountsCompanion(currencyCode: Value('USD')),
      );
      BookingRates rates(String rate) => BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate(rate),
      });
      final categories = singleAllocation(accountId: 'food', amount: original);
      final payments = singleAllocation(accountId: 'cash', amount: original);
      final parent = await posting.createExpense(
        CreateExpenseCommand(
          amount: original,
          bookingRates: rates('7'),
          categoryAllocations: categories,
          settlementAllocations: payments,
          occurredAt: date,
        ),
      );
      final refund = await posting.createRefund(
        CreateRefundCommand(
          parentTransactionId: parent.transactionId,
          amount: original,
          bookingRates: rates('36/5'),
          categoryAllocations: categories,
          settlementAllocations: payments,
          occurredAt: date,
        ),
      );
      final group = (await transactions.findByParentId(parent.transactionId))!;
      expect(group.refundedTotal(), original);
      expect(group.remainingRefundableCategoryAllocations(), isEmpty);
      expect(
        (await transactions.findCompleteById(refund.transactionId))!.baseAmount,
        Money.parse('720', currency: Currency.cny),
      );
      await expectReporting(-2000, -2000);
      final query = TransactionQueryServiceImpl(
        baseCurrency: Currency.cny,
        transactionRead: DriftTransactionReadRepository(
          db,
          baseCurrency: Currency.cny,
        ),
        entryRead: DriftEntryReadRepository(db, baseCurrency: Currency.cny),
        lineRead: DriftTransactionLineReadRepository(
          db,
          baseCurrency: Currency.cny,
        ),
        accountQuery: AccountQueryServiceImpl(
          accounts: DriftAccountQueryRepository(db),
        ),
        counterpartyRepository: FakeCounterpartyRepository(),
        metricsSource: metrics,
      );
      for (final scope in [
        TransactionScopeFilter.stats,
        TransactionScopeFilter.budget,
      ]) {
        final rows = await query.findTransactions(
          TransactionListQuery(
            match: const TransactionImpactMatch(categoryAccountIds: {'food'}),
            occurredFrom: window.from,
            occurredUntil: window.until,
            scope: scope,
            topLevelOnly: false,
            limit: null,
          ),
        );
        final contributions = {
          for (final row in rows)
            row.id: row.impactsByAccountId['food']!.netChange,
        };
        expect(contributions, {
          parent.transactionId: Money.parse('700', currency: Currency.cny),
          refund.transactionId: Money.parse('-720', currency: Currency.cny),
        });
        final aggregate = await metrics.aggregateByAccountType(
          accountTypes: {AccountType.expense},
          scope: scope,
          window: window,
        );
        expect(
          contributions.values
              .fold(Money.zero(Currency.cny), (sum, m) => sum + m)
              .minorUnits,
          aggregate[AccountType.expense],
        );
        expect(
          rows
              .map((row) => row.impactsByAccountId['cash']!.netChange)
              .fold(Money.zero(Currency.usd), (sum, m) => sum + m),
          Money.zero(Currency.usd),
        );
      }
    },
  );

  test(
    'USD expense balances different category and settlement splits and rejects mixed-currency settlement atomically',
    () async {
      for (final (id, type, subtype, profile, currency) in [
        (
          'cash-usd',
          AccountType.asset,
          AccountSubtype.fund,
          'ledger.fund',
          'USD',
        ),
        (
          'cash-usd-2',
          AccountType.asset,
          AccountSubtype.fund,
          'ledger.fund',
          'USD',
        ),
        ('transport', AccountType.expense, null, null, 'CNY'),
      ]) {
        await db
            .into(db.accounts)
            .insert(
              AccountsCompanion.insert(
                id: id,
                name: id,
                accountType: type,
                accountSubtype: Value(subtype),
                accountProfileKey: Value(profile),
                currencyCode: Value(currency),
              ),
            );
      }
      await (db.update(db.accounts)..where((a) => a.id.equals('cash'))).write(
        const AccountsCompanion(currencyCode: Value('USD')),
      );

      final amount = Money.parse('10.01', currency: Currency.usd);
      final result = await posting.createExpense(
        CreateExpenseCommand(
          amount: amount,
          bookingRates: BookingRates(Currency.cny, {
            Currency.usd: BookingRates.decodeRate('7'),
          }),
          categoryAllocations: [
            AccountAmountAllocation(
              accountId: 'food',
              amount: Money.parse('6.01', currency: Currency.usd),
            ),
            AccountAmountAllocation(
              accountId: 'transport',
              amount: Money.parse('4', currency: Currency.usd),
            ),
          ],
          settlementAllocations: [
            AccountAmountAllocation(
              accountId: 'cash',
              amount: Money.parse('5', currency: Currency.usd),
            ),
            AccountAmountAllocation(
              accountId: 'cash-usd',
              amount: Money.parse('5.01', currency: Currency.usd),
            ),
          ],
          occurredAt: date,
        ),
      );

      final saved = (await transactions.findCompleteById(
        result.transactionId,
      ))!;
      expect(saved.primaryAmount, amount);
      expect(
        saved.lines
            .where((line) => line.role == TransactionRole.category)
            .fold(
              Money.zero(Currency.cny),
              (sum, line) => sum + line.baseAmount,
            ),
        Money.parse('70.07', currency: Currency.cny),
      );
      expect(
        saved.lines
            .where((line) => line.role == TransactionRole.settlementOut)
            .fold(
              Money.zero(Currency.cny),
              (sum, line) => sum + line.baseAmount,
            ),
        Money.parse('70.07', currency: Currency.cny),
      );
      final before = await db.select(db.transactions).get();
      final balancesBefore = await transactions.findAccountsByIds({
        'cash',
        'cash-usd',
      });

      await expectLater(
        posting.createExpense(
          CreateExpenseCommand(
            amount: Money.parse('1', currency: Currency.usd),
            bookingRates: BookingRates(Currency.cny, {
              Currency.usd: BookingRates.decodeRate('7'),
            }),
            categoryAllocations: singleAllocation(
              accountId: 'food',
              amount: Money.parse('1', currency: Currency.usd),
            ),
            settlementAllocations: singleAllocation(
              accountId: 'bank',
              amount: Money.parse('1', currency: Currency.usd),
            ),
            occurredAt: date,
          ),
        ),
        throwsA(isA<ArgumentError>()),
      );

      expect(await db.select(db.transactions).get(), hasLength(before.length));
      final balancesAfter = await transactions.findAccountsByIds({
        'cash',
        'cash-usd',
      });
      expect(
        {for (final account in balancesAfter) account.id: account.balance},
        {for (final account in balancesBefore) account.id: account.balance},
      );
    },
  );

  for (final repayment in [false, true]) {
    test(
      '${repayment ? "owned repayment" : "transfer"} counts only fees and interest',
      () async {
        final result = repayment
            ? await posting.createRepayment(
                CreateRepaymentCommand(
                  bookingRates: testBookingRates(),
                  principal: Money.parse('100', currency: Currency.cny),
                  interest: Money.parse('3', currency: Currency.cny),
                  fee: Money.parse('2', currency: Currency.cny),
                  liabilityAccountId: 'loan',
                  paidFromAccountId: 'cash',
                  occurredAt: date,
                  ownership: const TransactionOwnership(
                    ownerType: 'credit.repayment',
                    ownerId: 'repayment',
                  ),
                ),
              )
            : await posting.createTransfer(
                CreateTransferCommand.simple(
                  bookingRates: testBookingRates(),
                  amount: Money.parse('100', currency: Currency.cny),
                  feeAmount: Money.parse('5', currency: Currency.cny),
                  fromAccountId: 'cash',
                  toAccountId: 'bank',
                  occurredAt: date,
                ),
              );
        await updates.updateTags(
          UpdateTransactionTagsCommand(
            transactionId: result.transactionId,
            tagIds: {'travel'},
          ),
        );
        final original = await transactions.findCompleteById(
          result.transactionId,
        );
        final balances = {
          for (final row in await db.select(db.accounts).get())
            row.id: row.balanceMinor,
        };
        for (final (stats, budget, expenseExpected, budgetExpected) in [
          (false, false, 500, 500),
          (true, false, 0, 500),
          (false, true, 500, 0),
          (true, true, 0, 0),
        ]) {
          await updates.updateReportingFlag(
            UpdateTransactionReportingFlagCommand(
              transactionId: result.transactionId,
              isExcludedFromStats: stats,
              isExcludedFromBudget: budget,
            ),
          );
          await expectReporting(expenseExpected, budgetExpected);
          final current = await transactions.findCompleteById(
            result.transactionId,
          );
          expect(current!.isExcludedFromStats, stats);
          expect(current.isExcludedFromBudget, budget);
          expect(current.hasSameAccountingExpressionAs(original!), isTrue);
          expect({
            for (final row in await db.select(db.accounts).get())
              row.id: row.balanceMinor,
          }, balances);
        }
        if (repayment) {
          await editing.editRepayment(
            EditRepaymentCommand(
              transactionId: result.transactionId,
              paidFromAccountId: 'bank',
            ),
          );
        } else {
          await editing.editTransfer(
            EditTransferCommand(
              transactionId: result.transactionId,
              amount: Money.parse('120', currency: Currency.cny),
            ),
          );
        }
        final edited = await transactions.findCompleteById(
          result.transactionId,
        );
        expect(edited!.isExcludedFromStats, isTrue);
        expect(edited.isExcludedFromBudget, isTrue);
        expect(edited.ownership?.ownerType, original!.ownership?.ownerType);
        expect(edited.ownership?.ownerId, original.ownership?.ownerId);
        expect(await tags.transactionTagIds(result.transactionId), {'travel'});
        await expectReporting(0, 0);
      },
    );
  }

  test(
    'repayment discount income remains separate from interest and fee expenses',
    () async {
      final result = await posting.createRepayment(
        CreateRepaymentCommand(
          bookingRates: testBookingRates(),
          principal: Money.parse('100', currency: Currency.cny),
          interest: Money.parse('3', currency: Currency.cny),
          fee: Money.parse('2', currency: Currency.cny),
          discount: Money.parse('1', currency: Currency.cny),
          liabilityAccountId: 'loan',
          paidFromAccountId: 'cash',
          occurredAt: date,
        ),
      );
      await updates.updateTags(
        UpdateTransactionTagsCommand(
          transactionId: result.transactionId,
          tagIds: {'travel'},
        ),
      );
      await expectReporting(500, 500, income: 100);
      await updates.updateReportingFlag(
        UpdateTransactionReportingFlagCommand(
          transactionId: result.transactionId,
          isExcludedFromBudget: true,
        ),
      );
      await expectReporting(500, 0, income: 100);
      await updates.updateReportingFlag(
        UpdateTransactionReportingFlagCommand(
          transactionId: result.transactionId,
          isExcludedFromStats: true,
        ),
      );
      await expectReporting(0, 0);
    },
  );

  test(
    'transfer fee and discount adjust source while recipient receives full amount',
    () async {
      final result = await posting.createTransfer(
        CreateTransferCommand.simple(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          feeAmount: Money.parse('5', currency: Currency.cny),
          discountAmount: Money.parse('2', currency: Currency.cny),
          fromAccountId: 'cash',
          toAccountId: 'bank',
          occurredAt: date,
        ),
      );
      final original = await transactions.findCompleteById(
        result.transactionId,
      );

      expect(
        original!.primaryAmount,
        Money.parse('100', currency: Currency.cny),
      );
      expect(
        original.entries
            .singleWhere((entry) => entry.accountId == 'cash')
            .amount,
        Money.parse('103', currency: Currency.cny),
      );
      expect(
        original.entries
            .singleWhere((entry) => entry.accountId == 'bank')
            .amount,
        Money.parse('100', currency: Currency.cny),
      );
      expect(
        original.amountOf(TransactionRole.discount),
        Money.parse('2', currency: Currency.cny),
      );
      await expectReporting(500, 500, income: 200);

      await editing.editTransfer(
        EditTransferCommand(
          transactionId: result.transactionId,
          discountAmount: Money.zero(Currency.cny),
        ),
      );

      final edited = await transactions.findCompleteById(result.transactionId);
      expect(
        edited!.entries
            .singleWhere((entry) => entry.accountId == 'cash')
            .amount,
        Money.parse('105', currency: Currency.cny),
      );
      expect(edited.linesOf(TransactionRole.discount), isEmpty);
      await expectReporting(500, 500);
    },
  );

  test('pure transfer retains flags when a fee is later added', () async {
    final result = await posting.createTransfer(
      CreateTransferCommand.simple(
        bookingRates: testBookingRates(),
        amount: Money.parse('100', currency: Currency.cny),
        fromAccountId: 'cash',
        toAccountId: 'bank',
        occurredAt: date,
      ),
    );
    await updates.updateReportingFlag(
      UpdateTransactionReportingFlagCommand(
        transactionId: result.transactionId,
        isExcludedFromStats: true,
      ),
    );
    await expectReporting(0, 0);
    await editing.editTransfer(
      EditTransferCommand(
        transactionId: result.transactionId,
        feeAmount: Money.parse('5', currency: Currency.cny),
      ),
    );
    await expectReporting(0, 500);
    await updates.updateReportingFlag(
      UpdateTransactionReportingFlagCommand(
        transactionId: result.transactionId,
        isExcludedFromStats: false,
      ),
    );
    await expectReporting(500, 500);
  });

  test(
    'cross-currency transfer stores both principals, rebooks only the difference and reverses original balances',
    () async {
      final usd = Money.parse('108', currency: Currency.usd);
      final eur = Money.parse('100', currency: Currency.eur);
      final rates = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('361/54'),
        Currency.eur: BookingRates.decodeRate('723/100'),
      });
      for (final (id, currency) in [
        ('cash', Currency.usd),
        ('bank', Currency.eur),
      ]) {
        await (db.update(db.accounts)..where((r) => r.id.equals(id))).write(
          AccountsCompanion(currencyCode: Value(currency.code)),
        );
      }
      final id = (await posting.createTransfer(
        CreateTransferCommand(
          amount: usd,
          incomingAmount: eur,
          bookingRates: rates,
          occurredAt: date,
          outgoingAllocations: singleAllocation(accountId: 'cash', amount: usd),
          incomingAllocations: singleAllocation(accountId: 'bank', amount: eur),
        ),
      )).transactionId;
      final initial = (await transactions.findCompleteById(id))!;
      expect(initial.primaryAmount, usd);
      expect(initial.baseAmount, Money.parse('722', currency: Currency.cny));
      expect(initial.amountOf(TransactionRole.settlementIn), eur);
      expect(
        initial.amountOf(TransactionRole.exchangeGain),
        Money.parse('1', currency: Currency.cny),
      );
      await expectReporting(0, 0, income: 100);
      await editing.editTransfer(
        EditTransferCommand(
          transactionId: id,
          incomingAmount: Money.parse('99', currency: Currency.eur),
        ),
      );
      final edited = (await transactions.findCompleteById(id))!;
      expect(edited.primaryAmount, usd);
      expect(edited.amountOf(TransactionRole.exchangeGain), isNull);
      expect(
        edited.amountOf(TransactionRole.exchangeLoss),
        Money.parse('6.23', currency: Currency.cny),
      );
      await expectReporting(623, 623);
      await editing.deleteTransaction(
        DeleteTransactionCommand(transactionId: id),
      );
      for (final account in await transactions.findAccountsByIds({
        'cash',
        'bank',
      })) {
        expect(account.balance.minorUnits, 0);
      }
      await expectReporting(0, 0);
    },
  );

  test(
    'cross-currency transfer allocates both currencies, supports gain zero and loss edits, and reverses all balances on delete',
    () async {
      for (final (id, currency) in [
        ('cash', Currency.usd),
        ('cash-usd-2', Currency.usd),
        ('bank', Currency.eur),
        ('bank-eur-2', Currency.eur),
      ]) {
        if (id == 'cash' || id == 'bank') {
          await (db.update(db.accounts)..where((a) => a.id.equals(id))).write(
            AccountsCompanion(currencyCode: Value(currency.code)),
          );
        } else {
          await db
              .into(db.accounts)
              .insert(
                AccountsCompanion.insert(
                  id: id,
                  name: id,
                  accountType: AccountType.asset,
                  accountSubtype: const Value(AccountSubtype.fund),
                  accountProfileKey: const Value('ledger.fund'),
                  currencyCode: Value(currency.code),
                ),
              );
        }
      }
      final usd = Money.parse('108', currency: Currency.usd);
      final eur = Money.parse('100', currency: Currency.eur);
      final usdAllocation = [
        AccountAmountAllocation(
          accountId: 'cash',
          amount: Money.parse('50', currency: Currency.usd),
        ),
        AccountAmountAllocation(
          accountId: 'cash-usd-2',
          amount: Money.parse('58', currency: Currency.usd),
        ),
      ];
      final eurAllocation = [
        AccountAmountAllocation(
          accountId: 'bank',
          amount: Money.parse('60', currency: Currency.eur),
        ),
        AccountAmountAllocation(
          accountId: 'bank-eur-2',
          amount: Money.parse('40', currency: Currency.eur),
        ),
      ];
      BookingRates rates(String eurRate) => BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('361/54'),
        Currency.eur: BookingRates.decodeRate(eurRate),
      });

      final id = (await posting.createTransfer(
        CreateTransferCommand(
          amount: usd,
          incomingAmount: eur,
          bookingRates: rates('723/100'),
          occurredAt: date,
          outgoingAllocations: usdAllocation,
          incomingAllocations: eurAllocation,
        ),
      )).transactionId;
      var saved = (await transactions.findCompleteById(id))!;
      expect(saved.primaryAmount, usd);
      expect(saved.baseAmount, Money.parse('722', currency: Currency.cny));
      expect(saved.amountOf(TransactionRole.settlementIn), eur);
      expect(
        saved.amountOf(TransactionRole.exchangeGain),
        Money.parse('1', currency: Currency.cny),
      );
      expect(
        saved.lines
            .where((line) => line.role == TransactionRole.settlementOut)
            .map((line) => line.baseAmount.minorUnits)
            .reduce((a, b) => a + b),
        72200,
      );
      expect(
        saved.lines
            .where((line) => line.role == TransactionRole.settlementIn)
            .map((line) => line.baseAmount.minorUnits)
            .reduce((a, b) => a + b),
        72300,
      );

      await editing.editTransfer(
        EditTransferCommand(transactionId: id, bookingRates: rates('361/50')),
      );
      saved = (await transactions.findCompleteById(id))!;
      expect(saved.amountOf(TransactionRole.exchangeGain), isNull);
      expect(saved.amountOf(TransactionRole.exchangeLoss), isNull);

      await editing.editTransfer(
        EditTransferCommand(
          transactionId: id,
          incomingAmount: Money.parse('99', currency: Currency.eur),
          incomingAllocations: [
            AccountAmountAllocation(
              accountId: 'bank',
              amount: Money.parse('59', currency: Currency.eur),
            ),
            AccountAmountAllocation(
              accountId: 'bank-eur-2',
              amount: Money.parse('40', currency: Currency.eur),
            ),
          ],
        ),
      );
      saved = (await transactions.findCompleteById(id))!;
      expect(saved.amountOf(TransactionRole.exchangeGain), isNull);
      expect(
        saved.amountOf(TransactionRole.exchangeLoss),
        Money.parse('7.22', currency: Currency.cny),
      );

      await editing.deleteTransaction(
        DeleteTransactionCommand(transactionId: id),
      );
      for (final account in await transactions.findAccountsByIds({
        'cash',
        'cash-usd-2',
        'bank',
        'bank-eur-2',
      })) {
        expect(account.balance.minorUnits, 0);
      }
    },
  );

  test(
    'refund follows group flags and cannot update flags or tags independently',
    () async {
      final parent = await posting.createExpense(
        CreateExpenseCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          occurredAt: date,
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: Money.parse('100', currency: Currency.cny),
          ),
          settlementAllocations: singleAllocation(
            accountId: 'cash',
            amount: Money.parse('100', currency: Currency.cny),
          ),
        ),
      );
      await updates.updateTags(
        UpdateTransactionTagsCommand(
          transactionId: parent.transactionId,
          tagIds: {'travel'},
        ),
      );
      Future<PostedTransactionResult> refund(String amount) =>
          posting.createRefund(
            CreateRefundCommand(
              bookingRates: testBookingRates(),
              parentTransactionId: parent.transactionId,
              amount: Money.parse(amount, currency: Currency.cny),
              occurredAt: date,
              categoryAllocations: singleAllocation(
                accountId: 'food',
                amount: Money.parse(amount, currency: Currency.cny),
              ),
              settlementAllocations: singleAllocation(
                accountId: 'bank',
                amount: Money.parse(amount, currency: Currency.cny),
              ),
            ),
          );
      final child = await refund('20');
      await expectReporting(8000, 8000);
      await updates.updateReportingFlag(
        UpdateTransactionReportingFlagCommand(
          transactionId: parent.transactionId,
          isExcludedFromStats: true,
          isExcludedFromBudget: true,
        ),
      );
      expect(
        (await transactions.findById(child.transactionId))!.isExcludedFromStats,
        isTrue,
      );
      expect(
        (await transactions.findById(
          child.transactionId,
        ))!.isExcludedFromBudget,
        isTrue,
      );
      await expectReporting(0, 0);
      await expectLater(
        updates.updateReportingFlag(
          UpdateTransactionReportingFlagCommand(
            transactionId: child.transactionId,
            isExcludedFromStats: false,
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      await expectLater(
        updates.updateTags(
          UpdateTransactionTagsCommand(
            transactionId: child.transactionId,
            tagIds: {},
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(await tags.transactionTagIds(child.transactionId), {'travel'});
      final later = await refund('10');
      expect(
        (await transactions.findById(
          later.transactionId,
        ))!.isExcludedFromBudget,
        isTrue,
      );
      await updates.updateReportingFlag(
        UpdateTransactionReportingFlagCommand(
          transactionId: parent.transactionId,
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
        ),
      );
      await expectReporting(7000, 7000);
      final rows =
          await DriftTransactionReadRepository(db, baseCurrency: Currency.cny)
              .watchPage(
                TransactionPageQuery(
                  match: const TransactionImpactMatch(
                    categoryAccountIds: {'food'},
                  ),
                  scope: TransactionScopeFilter.stats,
                  topLevelOnly: false,
                  limit: null,
                ),
              )
              .first;
      expect(rows.map((row) => row.id).toSet(), {
        parent.transactionId,
        child.transactionId,
        later.transactionId,
      });
    },
  );

  test(
    'closed advance allows metadata and receipt account changes but keeps amounts locked',
    () async {
      final parent = await posting.createAdvance(
        CreateAdvanceCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          receivableAccountId: 'receivable',
          occurredAt: date,
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: Money.parse('100', currency: Currency.cny),
          ),
          selfBorneAllocations: const [],
          ownership: const TransactionOwnership(
            ownerType: 'orchestration.advance',
            ownerId: 'advance-case',
          ),
          settlementAllocations: singleAllocation(
            accountId: 'cash',
            amount: Money.parse('100', currency: Currency.cny),
          ),
        ),
      );
      final receipt = await posting.createAdvanceCollection(
        CreateAdvanceCollectionCommand(
          bookingRates: testBookingRates(),
          advanceTransactionId: parent.transactionId,
          amount: Money.parse('60', currency: Currency.cny),
          receivableAccountId: 'receivable',
          settlementAllocations: singleAllocation(
            accountId: 'cash',
            amount: Money.parse('60', currency: Currency.cny),
          ),
          occurredAt: date,
        ),
      );
      final refund = await posting.createRefund(
        CreateRefundCommand(
          bookingRates: testBookingRates(),
          parentTransactionId: parent.transactionId,
          amount: Money.parse('20', currency: Currency.cny),
          occurredAt: date,
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: Money.parse('20', currency: Currency.cny),
          ),
          settlementAllocations: singleAllocation(
            accountId: 'cash',
            amount: Money.parse('20', currency: Currency.cny),
          ),
        ),
      );
      await posting.settleAdvance(
        CreateAdvanceSettlementCommand(
          bookingRates: testBookingRates(),
          advanceTransactionId: parent.transactionId,
          actualReceivedAmount: Money.parse('20', currency: Currency.cny),
          receivableAccountId: 'receivable',
          occurredAt: date,
          settlementAllocations: singleAllocation(
            accountId: 'cash',
            amount: Money.parse('20', currency: Currency.cny),
          ),
          gapExpenseAllocations: const [],
        ),
      );
      await updates.updateBasicInfo(
        UpdateTransactionBasicInfoCommand(
          transactionId: receipt.transactionId,
          occurredAt: date.add(const Duration(hours: 1)),
        ),
      );
      await editing.editAdvanceCollection(
        EditAdvanceCollectionCommand(
          transactionId: receipt.transactionId,
          settlementAllocations: singleAllocation(
            accountId: 'bank',
            amount: Money.parse('60', currency: Currency.cny),
          ),
        ),
      );
      await editing.editRefund(
        EditRefundCommand(
          transactionId: refund.transactionId,
          settlementAllocations: singleAllocation(
            accountId: 'bank',
            amount: Money.parse('20', currency: Currency.cny),
          ),
        ),
      );
      final group = await transactions.findByTransactionId(
        parent.transactionId,
      );
      expect(group!.advanceSettled, isTrue);
      expect(
        (await transactions.findCompleteById(
          receipt.transactionId,
        ))!.accountOf(TransactionRole.settlementIn),
        'bank',
      );
      expect(
        (await transactions.findCompleteById(
          refund.transactionId,
        ))!.accountOf(TransactionRole.settlementIn),
        'bank',
      );
      await expectLater(
        editing.editAdvanceCollection(
          EditAdvanceCollectionCommand(
            transactionId: receipt.transactionId,
            amount: Money.parse('61', currency: Currency.cny),
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      await expectLater(
        editing.editRefund(
          EditRefundCommand(
            transactionId: refund.transactionId,
            amount: Money.parse('21', currency: Currency.cny),
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      await expectLater(
        editing.deleteTransaction(
          DeleteTransactionCommand(transactionId: receipt.transactionId),
        ),
        throwsA(isA<BusinessException>()),
      );
    },
  );

  for (final badDebt in [false, true]) {
    test(
      'USD itemized advance ${badDebt ? 'write-off' : 'collection'} settles original balance at its own rate',
      () async {
        await (db.update(db.accounts)
              ..where((a) => a.id.isIn(['cash', 'receivable'])))
            .write(const AccountsCompanion(currencyCode: Value('USD')));
        final accountRepo = DriftAccountRepository(db);
        final service = AdvanceOrchestrationAppServiceImpl(
          cases: DriftAdvanceCaseRepository(db),
          ledger: LedgerAdvancePort(
            posting: posting,
            editing: editing,
            groups: transactions,
          ),
          transactionRunner: DriftTransactionRunner(db),
          idGenerator: SequentialIdGenerator(prefix: 'fx-case'),
        );
        final principal = Money.parse('100', currency: Currency.usd),
            zero = Money.zero(Currency.usd);
        BookingRates rates(String r) => BookingRates(Currency.cny, {
          Currency.usd: BookingRates.decodeRate(r),
        });
        final parentId = await service.createExpenseScene(
          CreateExpenseSceneWorkflowCommand(
            amount: principal,
            bookingRates: rates('7'),
            target: const ItemizedAdvanceSceneTarget(
              scenario: AdvanceScenario.reimbursement,
              aaPeopleCount: 2,
              receivableAccountId: 'receivable',
            ),
            categoryAllocations: singleAllocation(
              accountId: 'food',
              amount: principal,
            ),
            settlementAllocations: singleAllocation(
              accountId: 'cash',
              amount: principal,
            ),
            occurredAt: date,
          ),
        );
        Future<String> postChild(BookingRates pricing) => badDebt
            ? service.createSettlement(
                CreateAdvanceSettlementWorkflowCommand(
                  advanceTransactionId: parentId,
                  receivableAccountId: 'receivable',
                  actualReceivedAmount: zero,
                  settlementAllocations: singleAllocation(
                    accountId: 'cash',
                    amount: zero,
                  ),
                  gapExpenseAllocations: const [],
                  shortfallKind: AdvanceShortfallKind.badDebt,
                  bookingRates: pricing,
                  occurredAt: date,
                ),
              )
            : service.createCollection(
                CreateAdvanceCollectionWorkflowCommand(
                  advanceTransactionId: parentId,
                  receivableAccountId: 'receivable',
                  amount: principal,
                  settlementAllocations: singleAllocation(
                    accountId: 'cash',
                    amount: principal,
                  ),
                  bookingRates: pricing,
                  occurredAt: date,
                ),
              );
        await expectLater(
          postChild(BookingRates.baseOnly(Currency.cny)),
          throwsA(anyOf(isA<ArgumentError>(), isA<BusinessException>())),
        );
        expect(
          (await transactions.findByTransactionId(parentId))!.childTransactions,
          isEmpty,
        );
        expect((await accountRepo.findById('receivable'))!.balance, principal);
        final childId = await postChild(rates('36/5'));
        final group = (await transactions.findByTransactionId(parentId))!;
        final child = group.childTransactions.single;
        expect(child.id, childId);
        expect(child.primaryAmount, badDebt ? zero : principal);
        expect(
          child.linesOf(TransactionRole.receivable).single.baseAmount,
          Money.parse('720', currency: Currency.cny),
        );
        expect(group.advanceSummary!.outstanding, zero);
        expect(group.advanceSummary!.gapAmount, badDebt ? -principal : zero);
        expect((await accountRepo.findById('receivable'))!.balance, zero);
        expect(
          (await accountRepo.findById('cash'))!.balance,
          badDebt ? -principal : zero,
        );
        if (badDebt) {
          expect(
            child
                .linesOf(TransactionRole.advanceBadDebtExpense)
                .single
                .baseAmount,
            Money.parse('720', currency: Currency.cny),
          );
        }
        Future<void> editChild(BookingRates? repriced) async {
          if (badDebt) {
            await service.editSettlement(
              EditAdvanceSettlementWorkflowCommand(
                transactionId: childId,
                bookingRates: repriced,
              ),
            );
          } else {
            await service.editCollection(
              EditAdvanceCollectionWorkflowCommand(
                transactionId: childId,
                bookingRates: repriced,
              ),
            );
          }
        }

        await editChild(null);
        expect(
          (await transactions.findById(
            childId,
          ))!.bookingRates.rateFor(Currency.usd),
          BookingRates.decodeRate('36/5'),
        );
        await editChild(rates('37/5'));
        expect(
          (await transactions.findCompleteById(
            childId,
          ))!.linesOf(TransactionRole.receivable).single.baseAmount,
          Money.parse('740', currency: Currency.cny),
        );
        expect((await accountRepo.findById('receivable'))!.balance, zero);
        await editing.deleteTransaction(
          DeleteTransactionCommand(transactionId: childId),
        );
        expect((await accountRepo.findById('receivable'))!.balance, principal);
      },
    );
  }

  test('advance conversion and amount edits preserve group flags', () async {
    final parent = await posting.createExpense(
      CreateExpenseCommand(
        bookingRates: testBookingRates(),
        amount: Money.parse('100', currency: Currency.cny),
        occurredAt: date,
        categoryAllocations: singleAllocation(
          accountId: 'food',
          amount: Money.parse('100', currency: Currency.cny),
        ),
        settlementAllocations: singleAllocation(
          accountId: 'cash',
          amount: Money.parse('100', currency: Currency.cny),
        ),
      ),
    );
    await updates.updateReportingFlag(
      UpdateTransactionReportingFlagCommand(
        transactionId: parent.transactionId,
        isExcludedFromStats: true,
        isExcludedFromBudget: true,
      ),
    );
    await editing.editAdvance(
      EditAdvanceCommand(
        transactionId: parent.transactionId,
        receivableAccountId: 'receivable',
      ),
    );
    final advanced = await transactions.findById(parent.transactionId);
    expect(advanced!.isExcludedFromStats, isTrue);
    expect(advanced.isExcludedFromBudget, isTrue);
    await editing.editExpense(
      EditExpenseCommand(transactionId: parent.transactionId),
    );
    await editing.editExpense(
      EditExpenseCommand(
        transactionId: parent.transactionId,
        amount: Money.parse('120', currency: Currency.cny),
      ),
    );
    await expectReporting(0, 0);
    await updates.updateReportingFlag(
      UpdateTransactionReportingFlagCommand(
        transactionId: parent.transactionId,
        isExcludedFromStats: false,
      ),
    );
    await expectReporting(12000, 0);
  });
}
