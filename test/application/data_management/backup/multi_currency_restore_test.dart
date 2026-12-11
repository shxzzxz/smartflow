import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_migration.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_instruction_resolver.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_posting_repository.dart';
import '../../../helper/sequential_id_generator.dart';
import '../../../helper/test_app_database.dart';

void main() {
  test('investment category migration reuses ordinary top-level parents', () {
    final upgraded = BackupMigration.upgrade(
      BackupSnapshot(
        tables: {
          'accounts': [
            {
              'id': 'income-root',
              'name': '投资收益',
              'accountType': 'income',
              'parentId': null,
            },
            {
              'id': 'expense-root',
              'name': '投资理财',
              'accountType': 'expense',
              'parentId': null,
            },
          ],
        },
        preferences: const {},
      ),
      fromVersion: 21,
    );
    final categories = upgraded.rows('accounts');
    expect(categories, hasLength(6));
    for (final child in categories.where((row) => row['systemKey'] != null)) {
      expect(
        child['parentId'],
        child['accountType'] == 'income' ? 'income-root' : 'expense-root',
      );
    }
  });
  test(
    'v20 upgrades all single-currency facts directly to the final contract',
    () {
      final snapshot = BackupSnapshot(
        preferences: const {'settings.sample': 'kept'},
        tables: {
          'accounts': [
            {'id': 'cash', 'balanceMinor': -1234, 'note': 'kept'},
          ],
          'amortization_plans': [
            {
              'id': 'plan',
              'totalAmountMinor': 123,
              'initialTransactionId': 'tx',
            },
          ],
          'transactions': [
            {'id': 'tx', 'primaryAmountMinor': 123, 'bookId': 'book'},
            {
              'id': 'child',
              'primaryAmountMinor': 0,
              'parentTransactionId': 'tx',
            },
          ],
          'transaction_lines': [
            {'id': 'line', 'transactionId': 'tx', 'amountMinor': 123},
          ],
          'entries': [
            {'id': 'entry', 'transactionId': 'tx', 'amountMinor': 123},
          ],
          'commercial_insurances': [
            {
              'id': 'policy',
              'coverageAmountMinor': 0,
              'premiumAmountMinor': null,
            },
          ],
          'social_contribution_records': [
            {
              'period': '2026-01',
              'contributionBaseMinor': null,
              'contributionAmountMinor': 300,
            },
          ],
          'budgets': [
            {'id': 'budget', 'amountMinor': 500},
          ],
        },
      );
      final upgraded = BackupMigration.upgrade(snapshot, fromVersion: 20);
      expect(upgraded.rows('accounts').where((row) => row['id'] == 'cash'), [
        {
          'id': 'cash',
          'balanceMinor': -1234,
          'note': 'kept',
          'currencyCode': 'CNY',
        },
      ]);
      expect(
        upgraded
            .rows('accounts')
            .where(
              (row) => const {
                'capitalGain',
                'capitalLoss',
                'investmentDividend',
                'investmentExpense',
              }.contains(row['systemKey']),
            ),
        hasLength(4),
      );
      expect(upgraded.rows('investment_activities'), isEmpty);
      expect(upgraded.rows('amortization_plans'), [
        {
          'id': 'plan',
          'totalAmountMinor': 123,
          'initialTransactionId': 'tx',
          'currencyCode': 'CNY',
        },
      ]);
      expect(upgraded.rows('transactions'), [
        {
          'id': 'tx',
          'primaryAmountMinor': 123,
          'bookId': 'book',
          'currencyCode': 'CNY',
          'baseAmountMinor': 123,
        },
        {
          'id': 'child',
          'primaryAmountMinor': 0,
          'parentTransactionId': 'tx',
          'currencyCode': 'CNY',
          'baseAmountMinor': 0,
        },
      ]);
      expect(upgraded.rows('transaction_lines'), [
        {
          'id': 'line',
          'transactionId': 'tx',
          'amountMinor': 123,
          'currencyCode': 'CNY',
          'baseAmountMinor': 123,
        },
      ]);
      expect(upgraded.rows('entries'), [
        {
          'id': 'entry',
          'transactionId': 'tx',
          'amountMinor': 123,
          'currencyCode': 'CNY',
          'baseAmountMinor': 123,
        },
      ]);
      expect(upgraded.rows('transaction_booking_rates'), [
        {'transactionId': 'tx', 'currencyCode': 'CNY', 'rate': '1'},
        {'transactionId': 'child', 'currencyCode': 'CNY', 'rate': '1'},
      ]);
      expect(upgraded.rows('commercial_insurances'), [
        {
          'id': 'policy',
          'coverageAmountMinor': 0,
          'coverageCurrencyCode': 'CNY',
          'premiumAmountMinor': null,
          'premiumCurrencyCode': null,
        },
      ]);
      expect(upgraded.rows('social_contribution_records'), [
        {
          'period': '2026-01',
          'contributionBaseMinor': null,
          'contributionBaseCurrencyCode': null,
          'contributionAmountMinor': 300,
          'contributionAmountCurrencyCode': 'CNY',
        },
      ]);
      expect(upgraded.rows('budgets'), snapshot.rows('budgets'));
      expect(upgraded.preferences, snapshot.preferences);
      expect(
        snapshot.rows('accounts').single.containsKey('currencyCode'),
        isFalse,
      );
      expect(snapshot.rows('transaction_booking_rates'), isEmpty);
      expect(
        BackupMigration.requiredTablesFor(20),
        isNot(contains('transaction_booking_rates')),
      );
      expect(
        BackupMigration.requiredTablesFor(21),
        contains('transaction_booking_rates'),
      );
    },
  );

  test(
    'expense keeps exact booked facts across backup, deletion, restore and rebuild',
    () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repo = DriftPostingRepository(db, baseCurrency: Currency.cny);
      final backup = BackupService(
        baseCurrency: Currency.cny,
        gateway: DriftBackupGateway(db, baseCurrency: Currency.cny),
        transactionRunner: DriftTransactionRunner(db),
      );
      final engine = PostingEngine(idGenerator: SequentialIdGenerator());
      final rate = BookingRates.decodeRate('361/54');
      final amount = Money.parse('108', currency: Currency.usd);
      AccountAmountAllocation split(String id, String n) =>
          AccountAmountAllocation(
            accountId: id,
            amount: Money.parse(n, currency: Currency.usd),
          );
      final original = engine.createExpense(
        ExpenseInstruction(
          amount: amount,
          bookingRates: BookingRates(Currency.cny, {Currency.usd: rate}),
          categoryAllocations: [
            split('food', '53.01'),
            split('travel', '54.99'),
          ],
          settlementAllocations: [split('cash', '108')],
          occurredAt: DateTime(2026),
        ),
      );
      await db.transaction(() => repo.save(original));
      final exported = await backup.export();
      await db.transaction(() => repo.deleteGroup(original.id));
      expect(await db.select(db.transactionBookingRates).get(), isEmpty);
      await backup.restore(await backup.prepareRestore(exported));
      final restored = (await repo.findCompleteById(original.id))!;
      expect(restored.primaryAmount, amount);
      expect(restored.baseAmount, Money.parse('722', currency: Currency.cny));
      expect(restored.bookingRates.rateFor(Currency.usd), rate);
      final rebuilt = engine.create(
        const DefaultPostingInstructionResolver().resolve(restored),
      );
      expect(
        rebuilt.entries.map((e) => e.baseAmount.minorUnits).toList()..sort(),
        [35438, 36762, 72200],
      );
      final foreignManifest = BackupManifest.fromJson({
        ...exported.manifest.toJson(),
        'baseCurrency': 'USD',
      });
      final gateway = DriftBackupGateway(db, baseCurrency: Currency.cny);
      final snapshot = await gateway.readSnapshot();
      for (final broken in [
        snapshot
            .rows(BackupTables.transactionBookingRates)
            .where((r) => r['currencyCode'] != 'USD'),
        snapshot
            .rows(BackupTables.transactionBookingRates)
            .map((r) => {...r, if (r['currencyCode'] == 'USD') 'rate': '0'}),
      ]) {
        await expectLater(
          gateway.prepareSnapshot(
            snapshot.copyWith(
              tables: {
                ...snapshot.tables,
                BackupTables.transactionBookingRates: broken,
              },
            ),
          ),
          throwsA(isA<BackupValidationException>()),
        );
      }
      await expectLater(
        backup.prepareRestore(
          BackupPackage(manifest: foreignManifest, files: exported.files),
        ),
        throwsA(isA<BackupValidationException>()),
      );
      expect(
        (await repo.findCompleteById(original.id))!.baseAmount,
        Money.parse('722', currency: Currency.cny),
      );
      await expectLater(
        db.transaction(
          () => repo.save(
            original.copyWith(bookingRates: BookingRates(Currency.usd)),
          ),
        ),
        throwsArgumentError,
      );
      expect(
        (await repo.findCompleteById(
          original.id,
        ))!.bookingRates.rateFor(Currency.usd),
        rate,
      );
    },
  );
}
