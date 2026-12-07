import 'package:smartflow/core/money/currency.dart';
import '../../../helper/backup_workflow.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/application/data_management/backup/backup_package_codec.dart';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/domain/credit/valobj/bill_enums.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../../helper/test_app_database.dart';

void main() {
  late AppDatabase database;
  late DriftBackupGateway gateway;
  late BackupService service;
  late Directory directory;

  setUp(() async {
    database = createTestDatabase();
    addTearDown(database.close);
    gateway = DriftBackupGateway(database, baseCurrency: Currency.cny);
    service = BackupService(
      baseCurrency: Currency.cny,
      gateway: gateway,
      transactionRunner: DriftTransactionRunner(database),
    );
    directory = await Directory.systemTemp.createTemp(
      'smartflow-credit-backup-',
    );
    addTearDown(() => directory.delete(recursive: true));

    await database.batch((batch) {
      batch.insert(
        database.accounts,
        AccountsCompanion.insert(
          id: 'credit-account',
          name: '信用账户',
          accountType: AccountType.liability,
          accountProfileKey: const Value('credit.credit'),
        ),
      );
      batch.insert(
        database.bills,
        BillsCompanion.insert(
          id: 'bill-1',
          accountId: 'credit-account',
          period: 202611,
          status: BillStatus.settled,
        ),
      );
      batch.insert(
        database.billItems,
        BillItemsCompanion.insert(
          id: 'bill-item-1',
          billId: 'bill-1',
          itemType: BillItemType.consumption,
          billingState: const Value(BillItemBillingState.billed),
          startInclusive: Value(DateTime(2026, 10, 1)),
          endInclusive: Value(DateTime(2026, 10, 31)),
          repaymentDate: DateTime(2026, 11, 10),
          expectedPrincipalMinor: 10000,
          expectedInterestMinor: 0,
          expectedFeeMinor: 0,
          status: BillItemStatus.overpaid,
        ),
      );
      batch.insert(
        database.repayments,
        RepaymentsCompanion.insert(
          id: 'repayment-1',
          repaymentType: 'BILL',
          targetType: 'BILL',
          targetId: 'bill-1',
          repaymentDate: DateTime(2026, 11, 10),
        ),
      );
      batch.insert(
        database.repaymentItems,
        RepaymentItemsCompanion.insert(
          id: 'repayment-item-1',
          repaymentId: 'repayment-1',
          billItemId: const Value('bill-item-1'),
          allocatedPrincipalMinor: 12000,
          allocatedInterestMinor: 0,
          allocatedFeeMinor: 0,
          allocatedDiscountMinor: 0,
        ),
      );
    });
  });

  test(
    'exports and restores overpaid bill items and their allocations',
    () async {
      final original = await gateway.readSnapshot();
      expect(original.rows('bill_items').single['status'], 'overpaid');

      await writeBackup(service, directory);
      final inspection = await readBackupContent(directory);
      expect(
        inspection.snapshot.rows('bill_items'),
        original.rows('bill_items'),
      );

      final target = createTestDatabase();
      addTearDown(target.close);
      final targetGateway = DriftBackupGateway(
        target,
        baseCurrency: Currency.cny,
      );
      final targetService = BackupService(
        baseCurrency: Currency.cny,
        gateway: targetGateway,
        transactionRunner: DriftTransactionRunner(target),
      );

      await restoreBackup(targetService, directory);

      final restored = await targetGateway.readSnapshot();
      for (final table in [
        'bills',
        'bill_items',
        'repayments',
        'repayment_items',
      ]) {
        expect(restored.rows(table), original.rows(table), reason: table);
      }
      expect(
        (await target.select(target.billItems).getSingle()).status,
        BillItemStatus.overpaid,
      );
      expect((await compareBackup(targetService, directory)).isNoop, isTrue);
    },
  );

  test(
    'rejects invalid bill item enums with table and field diagnostics',
    () async {
      final original = await gateway.readSnapshot();
      for (final field in ['itemType', 'billingState', 'status']) {
        for (final value in ['unknown', 1, null]) {
          final invalid = original.copyWith(
            tables: {
              ...original.tables,
              'bill_items': [
                {...original.rows('bill_items').single, field: value},
              ],
            },
          );
          await expectLater(
            service.prepareRestore(_package(invalid)),
            throwsA(
              isA<BackupValidationException>().having(
                (error) => error.message,
                'message',
                contains('bill_items.$field'),
              ),
            ),
            reason: '$field = $value',
          );
        }
      }
    },
  );

  test('exports every current bill lifecycle and item status', () async {
    for (final status in BillStatus.values) {
      await database
          .update(database.bills)
          .write(BillsCompanion(status: Value(status)));
      for (final billingState in BillItemBillingState.values) {
        for (final itemStatus in BillItemStatus.values) {
          await database
              .update(database.billItems)
              .write(
                BillItemsCompanion(
                  billingState: Value(billingState),
                  status: Value(itemStatus),
                ),
              );
          await writeBackup(service, directory);
          final snapshot = (await readBackupContent(directory)).snapshot;
          expect(snapshot.rows('bills').single['status'], status.name);
          expect(snapshot.rows('bill_items').single['status'], itemStatus.name);
          expect(
            snapshot.rows('bill_items').single['billingState'],
            billingState.name,
          );
        }
      }
    }
  });

  test(
    'preserves explicit repayment codes and rejects Dart enum names',
    () async {
      final original = await gateway.readSnapshot();
      final repayment = original.rows('repayments').single;
      expect(repayment['repaymentType'], 'BILL');
      expect(repayment['targetType'], 'BILL');

      for (final field in ['repaymentType', 'targetType']) {
        final invalid = original.copyWith(
          tables: {
            ...original.tables,
            'repayments': [
              {...repayment, field: 'bill'},
            ],
          },
        );
        await expectLater(
          service.prepareRestore(_package(invalid)),
          throwsA(isA<BackupValidationException>()),
          reason: field,
        );
      }
    },
  );

  test('restores nullable account codes and rejects unknown values', () async {
    final original = await gateway.readSnapshot();
    final account = original
        .rows('accounts')
        .singleWhere((row) => row['id'] == 'credit-account');
    expect(account['accountSubtype'], isNull);
    expect(account['systemKey'], isNull);
    final plan = await service.prepareRestore(await service.export());
    await plan.close();

    for (final field in ['accountSubtype', 'systemKey']) {
      for (final value in ['unknown', 1]) {
        final invalid = original.copyWith(
          tables: {
            ...original.tables,
            'accounts': [
              for (final row in original.rows('accounts'))
                if (row['id'] == 'credit-account')
                  {...row, field: value}
                else
                  row,
            ],
          },
        );
        await expectLater(
          service.prepareRestore(_package(invalid)),
          throwsA(
            isA<BackupValidationException>().having(
              (error) => error.message,
              'message',
              contains('accounts.$field'),
            ),
          ),
        );
      }
    }
  });
}

BackupPackage _package(BackupSnapshot snapshot) => BackupPackageCodec.encode(
  snapshot,
  assets: const {},
  appVersion: 'test',
  schemaVersion: 70,
  baseCurrency: 'CNY',
  minorUnit: 2,
  createdAt: DateTime.utc(2026, 1, 1),
  backupId: 'credit-backup-test',
);
