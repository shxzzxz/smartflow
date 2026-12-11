import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/infrastructure/database/database_provider.dart';

import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import '../../../helper/test_app_database.dart';

Money amount(int minor) => Money(minorUnits: minor, currency: Currency.cny);

void main() {
  late ProviderContainer container;
  late TransactionPostingAppService posting;
  late String accountId;
  final date = DateTime(2026, 1, 2);
  const owner = TransactionOwnership(
    ownerType: 'test.activity',
    ownerId: 'start',
  );

  setUp(() async {
    container = ProviderContainer(
      overrides: [testAppDatabaseOverride(), testLedgerConfigurationOverride()],
    );
    posting = container.read(transactionPostingAppServiceProvider);
    final db = container.read(appDatabaseProvider);
    final account =
        await (db.select(db.accounts)..where(
              (row) => row.accountProfileKey.equals('ledger.prepaidExpense'),
            ))
            .getSingle();
    accountId = account.id;
  });
  tearDown(() => container.dispose());

  AdjustBalanceByCommand command(int delta, {String? bookId}) =>
      AdjustBalanceByCommand(
        bookingRates: testBookingRates(),
        accountId: accountId,
        delta: amount(delta),
        occurredAt: date,
        ownership: owner,
        bookId: bookId,
        note: '期初业务事实',
      );

  Future<int> balance() async =>
      (await container.read(accountRepositoryProvider).findById(accountId))!
          .balance
          .minorUnits;

  test(
    'signed adjustments accumulate and preserve ownership and balanced entries',
    () async {
      final first = await posting.adjustBalanceBy(command(10000));
      final second = await posting.adjustBalanceBy(command(-2500));
      expect(await balance(), 7500);
      final repository = container.read(ledgerRepositoryProvider);
      for (final id in [first.transactionId, second.transactionId]) {
        final transaction = (await repository.findCompleteById(id))!;
        expect(transaction.ownership, owner);
        expect(transaction.businessPurpose, BusinessPurpose.balanceAdjustment);
        expect(transaction.occurredAt, date);
        expect(transaction.note, '期初业务事实');
        expect(
          transaction.entries.fold<int>(
            0,
            (sum, entry) =>
                sum +
                (entry.direction == EntryDirection.debit ? 1 : -1) *
                    entry.baseAmount.minorUnits,
          ),
          0,
        );
      }
      await container
          .read(transactionEditAppServiceProvider)
          .deleteTransaction(
            DeleteTransactionCommand(transactionId: second.transactionId),
          );
      expect(await balance(), 10000);
    },
  );

  test(
    'invalid target, zero delta and failed persistence leave the balance intact',
    () async {
      await posting.adjustBalanceBy(command(10000));
      for (final invalid in [
        command(-10001),
        command(0),
        command(1000, bookId: 'missing'),
      ]) {
        await expectLater(
          posting.adjustBalanceBy(invalid),
          throwsA(isA<BusinessException>()),
        );
        expect(await balance(), 10000);
      }
      final db = container.read(appDatabaseProvider);
      final rows = await (db.select(
        db.transactions,
      )..where((row) => row.ownerId.equals(owner.ownerId))).get();
      expect(rows, hasLength(1));
    },
  );

  test('absolute balance adjustment also preserves ownership', () async {
    final result = await posting.adjustBalance(
      AdjustBalanceCommand(
        bookingRates: testBookingRates(),
        accountId: accountId,
        targetBalance: amount(5000),
        occurredAt: date,
        ownership: owner,
      ),
    );
    final transaction = await container
        .read(ledgerRepositoryProvider)
        .findById(result.transactionId);
    expect(transaction!.ownership, owner);
    expect(await balance(), 5000);
  });
}
