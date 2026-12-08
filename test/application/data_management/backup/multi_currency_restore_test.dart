import 'package:flutter_test/flutter_test.dart';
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
