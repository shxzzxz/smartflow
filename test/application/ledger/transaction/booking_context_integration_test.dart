import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/ledger/service/posting/posting_engine.dart';
import 'package:smartflow/domain/ledger/valobj/account_amount_allocation.dart';
import 'package:smartflow/domain/ledger/valobj/posting_instruction.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/ledger/query/drift_ledger_configuration_query.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_posting_repository.dart';

import '../../../helper/sequential_id_generator.dart';
import '../../../helper/test_app_database.dart';

void main() {
  for (final original in [Currency.usd, Currency.cny]) {
    test(
      'USD dataset books, reads and restores ${original.code} through its rates',
      () async {
        final db = createTestDatabase();
        addTearDown(db.close);
        await db.customStatement(
          "UPDATE app_metadata SET value = 'USD' WHERE key = 'ledger.base_currency'",
        );
        final config = await DriftLedgerConfigurationQuery(db).read();
        final rates = original == Currency.usd
            ? BookingRates.baseOnly(config.baseCurrency)
            : BookingRates(config.baseCurrency, {
                Currency.cny: BookingRates.decodeRate('1/7'),
              });
        expect(rates.isBase(Currency.usd), isTrue);
        expect(rates.isBase(Currency.cny), isFalse);
        expect(rates.rateFor(Currency.usd), BookingRates.decodeRate('1'));
        final repo = DriftPostingRepository(
          db,
          baseCurrency: config.baseCurrency,
        );
        final backup = BackupService(
          baseCurrency: config.baseCurrency,
          gateway: DriftBackupGateway(db, baseCurrency: config.baseCurrency),
          transactionRunner: DriftTransactionRunner(db),
        );
        final amount = Money.parse(
          original == Currency.usd ? '10' : '70',
          currency: original,
        );
        AccountAmountAllocation allocation(String id) =>
            AccountAmountAllocation(accountId: id, amount: amount);
        final transaction = PostingEngine(idGenerator: SequentialIdGenerator())
            .createExpense(
              ExpenseInstruction(
                bookingRates: rates,
                amount: amount,
                categoryAllocations: [allocation('food')],
                settlementAllocations: [allocation('cash')],
                occurredAt: DateTime(2026),
              ),
            );
        expect(
          transaction.baseAmount,
          Money.parse('10', currency: Currency.usd),
        );
        await db.transaction(() => repo.save(transaction));
        final restored = (await repo.findCompleteById(transaction.id))!;
        expect(restored.primaryAmount, amount);
        expect(restored.baseAmount, transaction.baseAmount);
        expect(restored.bookingRates.baseCurrency, Currency.usd);
        expect(
          restored.entries.every(
            (entry) => entry.baseAmount.currency == Currency.usd,
          ),
          isTrue,
        );
        final package = await backup.export();
        expect(package.manifest.baseCurrency, 'USD');
        expect(package.manifest.minorUnit, 2);
        await db.transaction(() => repo.deleteGroup(transaction.id));
        await backup.restore(await backup.prepareRestore(package));
        expect(
          (await repo.findCompleteById(transaction.id))!.baseAmount,
          Money.parse('10', currency: Currency.usd),
        );
        final wrongBase = BackupManifest.fromJson({
          ...package.manifest.toJson(),
          'baseCurrency': 'CNY',
        });
        await expectLater(
          backup.prepareRestore(
            BackupPackage(manifest: wrongBase, files: package.files),
          ),
          throwsA(isA<BackupValidationException>()),
        );
        expect(
          (await DriftLedgerConfigurationQuery(db).read()).baseCurrency,
          Currency.usd,
        );
      },
    );
  }
}
