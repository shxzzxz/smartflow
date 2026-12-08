import 'package:smartflow/core/patch/patch.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import '../../../../helper/booking_context_fixtures.dart';
import 'package:smartflow/core/money/currency.dart';
import '../../../../helper/fake_book_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_command.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_edit_app_service.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_ledger_writer.dart';
import 'package:smartflow/application/ledger/transaction/command/transaction_posting_app_service.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/entity/account.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_account_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_posting_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_system_account_resolver.dart';

import '../../../../helper/fake_transaction_tag_repository.dart';
import '../../../../helper/fake_counterparty_repository.dart';
import '../../../../helper/sequential_id_generator.dart';
import '../../../../helper/test_app_database.dart';

void main() {
  for (final currency in [Currency.usd, Currency.jpy]) {
    test(
      '${currency.code} interest-free collection creates and edits without CNY zero',
      () async {
        final f = await _Fixture.create(currency: currency);
        addTearDown(f.close);
        final rates = BookingRates(Currency.cny, {
          currency: BookingRates.decodeRate('7'),
        });
        final amount = Money.parse('10', currency: currency);
        final created = await f.posting.createReceivableCollection(
          CreateReceivableCollectionCommand(
            bookingRates: rates,
            principal: amount,
            receivableAccountId: 'receivable',
            receiveAccountId: 'fund',
            occurredAt: DateTime(2026),
          ),
        );
        await f.editing.editReceivableCollection(
          EditReceivableCollectionCommand(
            transactionId: created.transactionId,
            principal: amount + amount,
          ),
        );
        final loaded = (await f.transactions.findById(created.transactionId))!;
        expect(loaded.primaryAmount, amount + amount);
        expect(loaded.baseAmount, Money.parse('140', currency: Currency.cny));
        expect(await f.balance('fund'), amount + amount);
        expect(await f.balance('receivable'), -(amount + amount));
      },
    );
  }

  test(
    'collection, bad debt, debt relief and repayment retain or correct booking rates',
    () async {
      final f = await _Fixture.create(currency: Currency.usd);
      addTearDown(f.close);
      Money usd(String value) => Money.parse(value, currency: Currency.usd);
      final rates = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('7'),
      });
      final corrected = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('8'),
      });
      await f.posting.createLending(
        CreateLendingCommand(
          bookingRates: rates,
          amount: usd('100'),
          receivableAccountId: 'receivable',
          paidFromAccountId: 'fund',
          occurredAt: DateTime(2026),
        ),
      );
      await f.posting.createBorrowing(
        CreateBorrowingCommand(
          bookingRates: rates,
          amount: usd('100'),
          liabilityAccountId: 'payable',
          receiveAccountId: 'fund',
          occurredAt: DateTime(2026),
        ),
      );
      final collection = await f.posting.createReceivableCollection(
        CreateReceivableCollectionCommand(
          bookingRates: rates,
          principal: usd('10'),
          receivableAccountId: 'receivable',
          receiveAccountId: 'fund',
          occurredAt: DateTime(2026),
        ),
      );
      final badDebt = await f.posting.createBadDebt(
        CreateBadDebtCommand(
          bookingRates: rates,
          amount: usd('10'),
          receivableAccountId: 'receivable',
          occurredAt: DateTime(2026),
          isExcludedFromStats: false,
          isExcludedFromBudget: false,
        ),
      );
      final relief = await f.posting.createDebtRelief(
        CreateDebtReliefCommand(
          bookingRates: rates,
          amount: usd('10'),
          liabilityAccountId: 'payable',
          occurredAt: DateTime(2026),
          isExcludedFromStats: false,
        ),
      );
      final repayment = await f.posting.createRepayment(
        CreateRepaymentCommand(
          bookingRates: rates,
          principal: usd('10'),
          liabilityAccountId: 'payable',
          paidFromAccountId: 'fund',
          occurredAt: DateTime(2026),
        ),
      );
      final edits =
          <String, Future<PostedTransactionResult> Function(BookingRates?)>{
            collection.transactionId: (value) =>
                f.editing.editReceivableCollection(
                  EditReceivableCollectionCommand(
                    transactionId: collection.transactionId,
                    bookingRates: value,
                  ),
                ),
            badDebt.transactionId: (value) => f.editing.editBadDebt(
              EditBadDebtCommand(
                transactionId: badDebt.transactionId,
                bookingRates: value,
                isExcludedFromStats: false,
                isExcludedFromBudget: false,
              ),
            ),
            relief.transactionId: (value) => f.editing.editDebtRelief(
              EditDebtReliefCommand(
                transactionId: relief.transactionId,
                bookingRates: value,
                isExcludedFromStats: false,
              ),
            ),
            repayment.transactionId: (value) => f.editing.editRepayment(
              EditRepaymentCommand(
                transactionId: repayment.transactionId,
                bookingRates: value,
              ),
            ),
          };
      for (final edit in edits.entries) {
        await edit.value(null);
        expect(
          (await f.transactions.findById(edit.key))!.baseAmount,
          Money.parse('70', currency: Currency.cny),
        );
        await edit.value(corrected);
        final loaded = (await f.transactions.findById(edit.key))!;
        expect(loaded.primaryAmount, usd('10'));
        expect(loaded.baseAmount, Money.parse('80', currency: Currency.cny));
        expect(
          loaded.bookingRates.rateFor(Currency.usd),
          BookingRates.decodeRate('8'),
        );
        expect(
          loaded.entries
              .where((e) => e.direction == EntryDirection.debit)
              .fold<int>(0, (v, e) => v + e.baseAmount.minorUnits),
          loaded.entries
              .where((e) => e.direction == EntryDirection.credit)
              .fold<int>(0, (v, e) => v + e.baseAmount.minorUnits),
        );
        await edit.value(null);
        expect(
          (await f.transactions.findById(edit.key))!.baseAmount,
          Money.parse('80', currency: Currency.cny),
        );
      }
      expect(await f.balance('receivable'), usd('80'));
      expect(await f.balance('payable'), usd('80'));
      expect(await f.balance('fund'), usd('0'));
    },
  );

  test(
    'refund rate correction reposts only the refund and keeps original balances',
    () async {
      final f = await _Fixture.create(currency: Currency.usd);
      addTearDown(f.close);
      await f.accounts.create(
        Account(
          id: 'food',
          name: 'Food',
          type: AccountType.expense,
          balance: Money.zero(Currency.cny),
        ),
      );
      final amount = Money.parse('10', currency: Currency.usd);
      final rates = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('7'),
      });
      final corrected = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('8'),
      });
      final expense = await f.posting.createExpense(
        CreateExpenseCommand(
          bookingRates: rates,
          amount: amount + amount,
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: amount + amount,
          ),
          settlementAllocations: singleAllocation(
            accountId: 'fund',
            amount: amount + amount,
          ),
          occurredAt: DateTime(2026),
        ),
      );
      final refund = await f.posting.createRefund(
        CreateRefundCommand(
          bookingRates: rates,
          amount: amount,
          parentTransactionId: expense.transactionId,
          categoryAllocations: singleAllocation(
            accountId: 'food',
            amount: amount,
          ),
          settlementAllocations: singleAllocation(
            accountId: 'fund',
            amount: amount,
          ),
          occurredAt: DateTime(2026),
        ),
      );
      await f.editing.editRefund(
        EditRefundCommand(
          transactionId: refund.transactionId,
          note: const Patch<String?>.set('unchanged rates'),
        ),
      );
      expect(
        (await f.transactions.findById(refund.transactionId))!.baseAmount,
        Money.parse('70', currency: Currency.cny),
      );
      await f.editing.editRefund(
        EditRefundCommand(
          transactionId: refund.transactionId,
          bookingRates: corrected,
        ),
      );
      expect(
        (await f.transactions.findById(refund.transactionId))!.baseAmount,
        Money.parse('80', currency: Currency.cny),
      );
      expect(
        (await f.transactions.findById(expense.transactionId))!.baseAmount,
        Money.parse('140', currency: Currency.cny),
      );
      expect(await f.balance('fund'), -amount);
      expect(
        await f.balance('food'),
        Money.parse('60', currency: Currency.cny),
      );
    },
  );

  test('lending and collection create, edit, and delete atomically', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);

    final lending = await fixture.posting.createLending(
      CreateLendingCommand(
        bookingRates: testBookingRates(),
        amount: Money.parse('200', currency: Currency.cny),
        receivableAccountId: 'receivable',
        paidFromAccountId: 'fund',
        occurredAt: DateTime(2026, 8, 20),
      ),
    );
    await fixture.editing.editLending(
      EditLendingCommand(
        transactionId: lending.transactionId,
        amount: Money.parse('250', currency: Currency.cny),
      ),
    );
    expect(
      await fixture.balance('fund'),
      Money.parse('-250', currency: Currency.cny),
    );
    expect(
      await fixture.balance('receivable'),
      Money.parse('250', currency: Currency.cny),
    );

    final collection = await fixture.posting.createReceivableCollection(
      CreateReceivableCollectionCommand(
        bookingRates: testBookingRates(),
        principal: Money.parse('50', currency: Currency.cny),
        interest: Money.parse('5', currency: Currency.cny),
        receivableAccountId: 'receivable',
        receiveAccountId: 'fund',
        occurredAt: DateTime(2026, 8, 21),
      ),
    );
    await fixture.editing.editReceivableCollection(
      EditReceivableCollectionCommand(
        transactionId: collection.transactionId,
        principal: Money.parse('80', currency: Currency.cny),
        interest: Money.parse('8', currency: Currency.cny),
      ),
    );
    expect(
      await fixture.balance('fund'),
      Money.parse('-162', currency: Currency.cny),
    );
    expect(
      await fixture.balance('receivable'),
      Money.parse('170', currency: Currency.cny),
    );

    await fixture.editing.deleteTransaction(
      DeleteTransactionCommand(transactionId: collection.transactionId),
    );
    await fixture.editing.deleteTransaction(
      DeleteTransactionCommand(transactionId: lending.transactionId),
    );
    expect(await fixture.balance('fund'), Money.zero(Currency.cny));
    expect(await fixture.balance('receivable'), Money.zero(Currency.cny));
    expect(
      await fixture.transactions.findById(collection.transactionId),
      isNull,
    );
    expect(await fixture.transactions.findById(lending.transactionId), isNull);
  });

  test(
    'bad debt edit restores its old balance impact before validation',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.close);
      await fixture.posting.createLending(
        CreateLendingCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          receivableAccountId: 'receivable',
          paidFromAccountId: 'fund',
          occurredAt: DateTime(2026, 8, 20),
        ),
      );
      final badDebt = await fixture.posting.createBadDebt(
        CreateBadDebtCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('40', currency: Currency.cny),
          receivableAccountId: 'receivable',
          occurredAt: DateTime(2026, 8, 21),
          isExcludedFromStats: true,
          isExcludedFromBudget: true,
        ),
      );
      final createdBadDebt = await fixture.transactions.findById(
        badDebt.transactionId,
      );
      expect(createdBadDebt!.isExcludedFromStats, isTrue);
      expect(createdBadDebt.isExcludedFromBudget, isTrue);

      await fixture.editing.editBadDebt(
        EditBadDebtCommand(
          transactionId: badDebt.transactionId,
          amount: Money.parse('100', currency: Currency.cny),
          isExcludedFromStats: true,
          isExcludedFromBudget: true,
        ),
      );
      expect(await fixture.balance('receivable'), Money.zero(Currency.cny));

      await expectLater(
        fixture.editing.editBadDebt(
          EditBadDebtCommand(
            transactionId: badDebt.transactionId,
            amount: Money.parse('100.01', currency: Currency.cny),
            isExcludedFromStats: true,
            isExcludedFromBudget: true,
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(await fixture.balance('receivable'), Money.zero(Currency.cny));

      await fixture.editing.deleteTransaction(
        DeleteTransactionCommand(transactionId: badDebt.transactionId),
      );
      expect(
        await fixture.balance('receivable'),
        Money.parse('100', currency: Currency.cny),
      );
    },
  );

  test(
    'debt relief edit restores its old balance impact before validation',
    () async {
      final fixture = await _Fixture.create();
      addTearDown(fixture.close);
      await fixture.posting.createBorrowing(
        CreateBorrowingCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          liabilityAccountId: 'payable',
          receiveAccountId: 'fund',
          occurredAt: DateTime(2026, 8, 20),
        ),
      );
      final relief = await fixture.posting.createDebtRelief(
        CreateDebtReliefCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('40', currency: Currency.cny),
          liabilityAccountId: 'payable',
          occurredAt: DateTime(2026, 8, 21),
          isExcludedFromStats: true,
        ),
      );

      await fixture.editing.editDebtRelief(
        EditDebtReliefCommand(
          transactionId: relief.transactionId,
          amount: Money.parse('100', currency: Currency.cny),
          isExcludedFromStats: true,
        ),
      );
      expect(await fixture.balance('payable'), Money.zero(Currency.cny));

      await expectLater(
        fixture.editing.editDebtRelief(
          EditDebtReliefCommand(
            transactionId: relief.transactionId,
            amount: Money.parse('100.01', currency: Currency.cny),
            isExcludedFromStats: true,
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(await fixture.balance('payable'), Money.zero(Currency.cny));

      await fixture.editing.deleteTransaction(
        DeleteTransactionCommand(transactionId: relief.transactionId),
      );
      expect(
        await fixture.balance('payable'),
        Money.parse('100', currency: Currency.cny),
      );
    },
  );

  test('borrowing and repayment accept payable and loan subtypes', () async {
    final fixture = await _Fixture.create();
    addTearDown(fixture.close);

    for (final liabilityId in ['payable', 'loan']) {
      await fixture.posting.createBorrowing(
        CreateBorrowingCommand(
          bookingRates: testBookingRates(),
          amount: Money.parse('100', currency: Currency.cny),
          liabilityAccountId: liabilityId,
          receiveAccountId: 'fund',
          occurredAt: DateTime(2026, 8, 20),
        ),
      );
      await fixture.posting.createRepayment(
        CreateRepaymentCommand(
          bookingRates: testBookingRates(),
          principal: Money.parse('30', currency: Currency.cny),
          liabilityAccountId: liabilityId,
          paidFromAccountId: 'fund',
          occurredAt: DateTime(2026, 8, 21),
        ),
      );
      expect(
        await fixture.balance(liabilityId),
        Money.parse('70', currency: Currency.cny),
      );
    }
  });
}

class _Fixture {
  _Fixture._({
    required this.database,
    required this.accounts,
    required this.transactions,
    required this.posting,
    required this.editing,
  });

  final AppDatabase database;
  final DriftAccountRepository accounts;
  final DriftPostingRepository transactions;
  final TransactionPostingAppServiceImpl posting;
  final TransactionEditAppServiceImpl editing;

  static Future<_Fixture> create({Currency currency = Currency.cny}) async {
    final database = createTestDatabase();
    final accounts = DriftAccountRepository(database);
    await accounts.create(
      Account(
        id: 'fund',
        name: 'Fund',
        type: AccountType.asset,
        subtype: AccountSubtype.fund,
        profileKey: 'ledger.fund',
        balance: Money.zero(currency),
      ),
    );
    await accounts.create(
      Account(
        id: 'receivable',
        name: 'Receivable',
        type: AccountType.asset,
        subtype: AccountSubtype.receivable,
        profileKey: 'ledger.receivable',
        balance: Money.zero(currency),
      ),
    );
    await accounts.create(
      Account(
        id: 'payable',
        name: 'Payable',
        type: AccountType.liability,
        subtype: AccountSubtype.payable,
        profileKey: 'ledger.payable',
        balance: Money.zero(currency),
      ),
    );
    await accounts.create(
      Account(
        id: 'loan',
        name: 'Loan',
        type: AccountType.liability,
        subtype: AccountSubtype.loan,
        profileKey: 'credit.loan',
        balance: Money.zero(currency),
      ),
    );

    final transactions = DriftPostingRepository(
      database,
      baseCurrency: Currency.cny,
    );
    final runner = DriftTransactionRunner(database);
    final resolver = DriftSystemAccountResolver(database);
    final ids = SequentialIdGenerator(prefix: 'receivable-payable');
    final writer = TransactionLedgerWriter(
      baseCurrency: Currency.cny,
      bookRepository: FakeBookRepository(),
      transactionRunner: runner,
      transactionRepository: transactions,
      transactionGroupRepository: transactions,
      accountRepository: accounts,
      transactionTagRepository: FakeTransactionTagRepository(),
      counterpartyRepository: FakeCounterpartyRepository(),
    );
    final posting = TransactionPostingAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: transactions,
      systemAccountResolver: resolver,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    final editing = TransactionEditAppServiceImpl(
      accountRepository: accounts,
      transactionGroupRepository: transactions,
      systemAccountResolver: resolver,
      ledgerWriter: writer,
      idGenerator: ids,
    );
    return _Fixture._(
      database: database,
      accounts: accounts,
      transactions: transactions,
      posting: posting,
      editing: editing,
    );
  }

  Future<Money> balance(String accountId) async =>
      (await accounts.findById(accountId))!.balance;

  Future<void> close() => database.close();
}
