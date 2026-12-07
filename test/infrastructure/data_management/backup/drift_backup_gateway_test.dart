import 'package:smartflow/core/money/currency.dart';
import '../../../helper/backup_workflow.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;

import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/domain/intake/import/import_models.dart';
import 'package:smartflow/domain/credit/valobj/bill_enums.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_repayment_repository.dart';
import 'dart:io';
import '../../../helper/test_app_database.dart';

void main() {
  late AppDatabase database;
  late DriftBackupGateway gateway;

  setUp(() {
    database = createTestDatabase();
    gateway = DriftBackupGateway(database, baseCurrency: Currency.cny);
  });

  tearDown(() async => database.close());

  test(
    'backup restores detached repayment items with their amounts and original bill',
    () async {
      await database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'loan',
              name: '贷款',
              accountType: AccountType.liability,
              accountSubtype: const Value(AccountSubtype.loan),
              accountProfileKey: const Value('credit.loan'),
            ),
          );
      await database
          .into(database.bills)
          .insert(
            BillsCompanion.insert(
              id: 'old-bill',
              accountId: 'loan',
              period: 202607,
              status: BillStatus.settled,
            ),
          );
      await database
          .into(database.repayments)
          .insert(
            RepaymentsCompanion.insert(
              id: 'repayment',
              repaymentType: 'BILL',
              targetType: 'BILL',
              targetId: 'old-bill',
              repaymentDate: DateTime(2026, 7, 15),
            ),
          );
      await database
          .into(database.repaymentItems)
          .insert(
            RepaymentItemsCompanion.insert(
              id: 'detached-item',
              repaymentId: 'repayment',
              allocatedPrincipalMinor: 20000,
              allocatedInterestMinor: 100,
              allocatedFeeMinor: 50,
              allocatedDiscountMinor: 20,
            ),
          );
      final directory = await Directory.systemTemp.createTemp(
        'smartflow-detached-repayment-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final service = BackupService(
        baseCurrency: Currency.cny,
        gateway: gateway,
        transactionRunner: DriftTransactionRunner(database),
      );
      await writeBackup(service, directory);
      await database.delete(database.repaymentItems).go();
      await database.delete(database.repayments).go();
      await restoreBackup(service, directory);
      final restored = (await DriftRepaymentRepository(
        database,
      ).findRepayment('repayment'))!;
      expect(restored.targetId, 'old-bill');
      expect(restored.repaymentDate, DateTime(2026, 7, 15));
      final item = restored.items.single;
      expect(item.id, 'detached-item');
      expect(item.billItemId, isNull);
      expect(item.allocated.principal.minorUnits, 20000);
      expect(item.allocated.interest.minorUnits, 100);
      expect(item.allocated.fee.minorUnits, 50);
      expect(item.allocated.discount.minorUnits, 20);
    },
  );

  test('reads and replaces all business tables in one gateway', () async {
    final before = await gateway.readSnapshot();

    expect(
      before.tables.keys,
      containsAll(<String>[
        'accounts',
        'transactions',
        'entries',
        'counterparties',
        'bills',
        'repayments',
        'import_batches',
      ]),
    );

    await replaceBackupSnapshot(gateway, before);
    final after = await gateway.readSnapshot();

    for (final table in before.tables.keys) {
      expect(after.rows(table), hasLength(before.rows(table).length));
    }
    expect(after.preferences, before.preferences);
  });

  test('round-trips amortization allocations', () async {
    await database
        .into(database.amortizationAllocations)
        .insert(
          AmortizationAllocationsCompanion.insert(
            id: 'period:period-1:category:1',
            subjectType: AmortizationSubjectType.period,
            subjectId: 'period-1',
            dimension: AmortizationAllocationDimension.category,
            lineNo: 1,
            accountId: 'rent',
            amountMinor: 1000,
          ),
        );

    final snapshot = await gateway.readSnapshot();
    await database.delete(database.amortizationAllocations).go();
    await replaceBackupSnapshot(gateway, snapshot);

    final restored = await database
        .select(database.amortizationAllocations)
        .getSingle();
    expect(restored.subjectId, 'period-1');
    expect(restored.subjectType, AmortizationSubjectType.period);
    expect(restored.dimension, AmortizationAllocationDimension.category);
    expect(restored.accountId, 'rent');
    expect(restored.amountMinor, 1000);
  });

  test('round-trips account reconciliation snapshots', () async {
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'cash',
            name: '现金',
            accountType: AccountType.asset,
          ),
        );
    await database
        .into(database.accountReconciliationSnapshots)
        .insert(
          AccountReconciliationSnapshotsCompanion.insert(
            accountId: 'cash',
            ledgerDateKey: 20260702,
            latestTransactionUpdatedAt: DateTime(2026, 7, 2, 12),
            transactionCount: 3,
            confirmedAt: DateTime(2026, 7, 3),
          ),
        );

    final snapshot = await gateway.readSnapshot();
    expect(snapshot.rows('account_reconciliation_snapshots'), hasLength(1));
    await database.delete(database.accountReconciliationSnapshots).go();
    await replaceBackupSnapshot(gateway, snapshot);

    final restored = await database
        .select(database.accountReconciliationSnapshots)
        .getSingle();
    expect(restored.accountId, 'cash');
    expect(restored.ledgerDateKey, 20260702);
    expect(restored.transactionCount, 3);
  });

  test(
    'serializes settings preferences without exporting metadata internals',
    () async {
      await database
          .into(database.appMetadata)
          .insert(
            AppMetadataCompanion.insert(key: 'settings.example', value: 'true'),
          );
      await database
          .into(database.appMetadata)
          .insertOnConflictUpdate(
            AppMetadataCompanion.insert(
              key: 'builtin_data_version',
              value: '10',
            ),
          );

      final snapshot = await gateway.readSnapshot();
      expect(snapshot.preferences, {'settings.example': 'true'});
    },
  );

  test('round-trips counterparties and transaction references', () async {
    await database
        .into(database.counterparties)
        .insert(CounterpartiesCompanion.insert(id: 'cp-ziroom', name: '自如'));
    await database
        .into(database.transactions)
        .insert(
          TransactionsCompanion.insert(
            id: 'tx-1',
            businessPurpose: BusinessPurpose.transfer,
            occurredAt: DateTime(2026, 1, 1),
            postedAt: DateTime(2026, 1, 1),
            primaryAmountMinor: 100,
            baseAmountMinor: 100,
            counterpartyId: const Value('cp-ziroom'),
            sourceKind: SourceKind.manual,
          ),
        );

    await database
        .into(database.transactionBookingRates)
        .insert(
          TransactionBookingRatesCompanion.insert(
            transactionId: 'tx-1',
            currencyCode: 'CNY',
            rate: '1',
          ),
        );
    final snapshot = await gateway.readSnapshot();
    await database.delete(database.transactions).go();
    await database.delete(database.counterparties).go();
    await replaceBackupSnapshot(gateway, snapshot);

    final transaction = await database
        .select(database.transactions)
        .getSingle();
    expect(transaction.counterpartyId, 'cp-ziroom');
    expect(
      (await database.select(database.counterparties).getSingle()).name,
      '自如',
    );
  });

  test('exports a real migrated database snapshot', () async {
    final directory = await Directory.systemTemp.createTemp(
      'smartflow-real-backup-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final service = BackupService(
      baseCurrency: Currency.cny,
      gateway: gateway,
      transactionRunner: DriftTransactionRunner(database),
    );

    final manifest = await writeBackup(service, directory);
    expect(manifest.files, isNotEmpty);
    expect(
      (await readBackupContent(directory)).snapshot.rows('accounts'),
      isNotEmpty,
    );
  });

  test('exports soft references whose targets were deleted', () async {
    await database
        .into(database.importEntityMappings)
        .insert(
          ImportEntityMappingsCompanion.insert(
            id: 'mapping',
            source: ImportSource.yimu,
            entityKind: ImportEntityKind.account,
            sourceEntityKey: 'account:deleted',
            targetAccountId: 'deleted-account',
          ),
        );
    await database
        .into(database.budgets)
        .insert(
          BudgetsCompanion.insert(
            id: 'budget',
            monthKey: 202601,
            accountId: const Value('deleted-category'),
            amountMinor: 100,
          ),
        );

    final directory = await Directory.systemTemp.createTemp(
      'smartflow-soft-reference-backup-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final service = BackupService(
      baseCurrency: Currency.cny,
      gateway: gateway,
      transactionRunner: DriftTransactionRunner(database),
    );

    await writeBackup(service, directory);

    final snapshot = (await readBackupContent(directory)).snapshot;
    expect(snapshot.rows('import_entity_mappings'), hasLength(1));
    expect(snapshot.rows('budgets'), hasLength(1));
  });
}
