import 'package:smartflow/core/money/currency.dart';
import '../../../helper/backup_workflow.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/domain/intake/import/import_models.dart';
import 'package:smartflow/domain/intake/import/import_persistence_models.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../../helper/test_app_database.dart';

void main() {
  test(
    'exports and restores every import source, batch status and mapping kind',
    () async {
      final source = createTestDatabase();
      addTearDown(source.close);
      final importedAt = DateTime(2026, 11, 27);
      await source.batch((batch) {
        for (final importSource in ImportSource.values) {
          for (final status in ImportBatchStatus.values) {
            batch.insert(
              source.importBatches,
              ImportBatchesCompanion.insert(
                id: '${importSource.name}-${status.name}',
                source: importSource,
                status: status,
                importedGroupCount: 0,
                createdTransactionCount: 0,
                skippedGroupCount: 0,
                importedAt: importedAt,
              ),
            );
          }
          for (final kind in ImportEntityKind.values) {
            batch.insert(
              source.importEntityMappings,
              ImportEntityMappingsCompanion.insert(
                id: '${importSource.name}-${kind.name}',
                source: importSource,
                entityKind: kind,
                sourceEntityKey: '${kind.name}:deleted',
                targetAccountId: 'deleted-account',
              ),
            );
          }
        }
      });
      final gateway = DriftBackupGateway(source, baseCurrency: Currency.cny);
      final original = await gateway.readSnapshot();
      expect(
        original.rows('import_batches').map((row) => row['source']).toSet(),
        containsAll(['yimu', 'alipay', 'wechat', 'jd']),
      );
      final directory = await Directory.systemTemp.createTemp(
        'smartflow-intake-backup-',
      );
      addTearDown(() => directory.delete(recursive: true));
      final service = BackupService(
        baseCurrency: Currency.cny,
        gateway: gateway,
        transactionRunner: DriftTransactionRunner(source),
      );

      await writeBackup(service, directory);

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
      for (final table in ['import_batches', 'import_entity_mappings']) {
        expect(restored.rows(table), original.rows(table), reason: table);
      }
      expect((await compareBackup(targetService, directory)).isNoop, isTrue);
    },
  );
}
