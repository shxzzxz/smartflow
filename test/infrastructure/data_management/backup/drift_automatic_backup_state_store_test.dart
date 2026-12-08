import 'package:smartflow/core/money/currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/automatic_backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_package_codec.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_automatic_backup_state_store.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';

import '../../../helper/test_app_database.dart';

void main() {
  late AppDatabase database;
  late DriftAutomaticBackupStateStore store;
  setUp(() {
    database = createTestDatabase();
    store = DriftAutomaticBackupStateStore(database);
  });
  tearDown(() => database.close());

  test(
    'device-local configuration and successful-save state survive a new store',
    () async {
      final time = DateTime.utc(2026, 1, 10);
      await store.save(
        AutomaticBackupState(
          settings: const AutomaticBackupSettings(
            enabled: true,
            intervalDays: 3,
            maxBackups: 5,
            directory: AutomaticBackupDirectory(
              location: 'content://documents/tree/backups',
              label: 'Backups',
            ),
          ),
          lastSuccessfulAt: time,
          lastBackupFilename: 'completed.zip',
          cleanupPending: true,
        ),
      );
      final restored = await DriftAutomaticBackupStateStore(database).read();
      expect(restored.settings.enabled, isTrue);
      expect(restored.settings.intervalDays, 3);
      expect(restored.settings.maxBackups, 5);
      expect(
        restored.settings.directory?.location,
        'content://documents/tree/backups',
      );
      expect(restored.lastSuccessfulAt, time);
      expect(restored.lastBackupFilename, 'completed.zip');
      expect(restored.cleanupPending, isTrue);
    },
  );

  test(
    'backup export and actual restore preserve the current device configuration',
    () async {
      await database
          .into(database.appMetadata)
          .insert(
            AppMetadataCompanion.insert(
              key: 'settings.test_value',
              value: 'old',
            ),
          );
      await store.save(
        const AutomaticBackupState(
          settings: AutomaticBackupSettings(
            enabled: true,
            directory: AutomaticBackupDirectory(
              location: '/old-device',
              label: 'old',
            ),
          ),
        ),
      );
      final backup = BackupService(
        baseCurrency: Currency.cny,
        gateway: DriftBackupGateway(database, baseCurrency: Currency.cny),
        transactionRunner: DriftTransactionRunner(database),
      );
      final package = await backup.export();
      final content = BackupPackageCodec.decode(package);
      expect(
        content.snapshot.preferences.keys,
        isNot(contains('backup.automatic.state')),
      );
      expect(
        content.snapshot.preferences.values.join(),
        isNot(contains('/old-device')),
      );

      final current = AutomaticBackupState(
        settings: const AutomaticBackupSettings(
          enabled: false,
          intervalDays: 2,
          maxBackups: 3,
          directory: AutomaticBackupDirectory(
            location: '/new-device',
            label: 'new',
          ),
        ),
        lastSuccessfulAt: DateTime.utc(2026, 2, 1),
        cleanupPending: true,
      );
      await store.save(current);
      await database
          .into(database.appMetadata)
          .insertOnConflictUpdate(
            AppMetadataCompanion.insert(
              key: 'settings.test_value',
              value: 'changed',
            ),
          );
      final plan = await backup.prepareRestore(package);
      expect(plan.diff.isNoop, isFalse);
      await backup.restore(plan);
      final after = await store.read();
      expect(after.settings.enabled, isFalse);
      expect(after.settings.intervalDays, 2);
      expect(after.settings.maxBackups, 3);
      expect(after.settings.directory?.location, '/new-device');
      expect(after.lastSuccessfulAt, current.lastSuccessfulAt);
      expect(after.cleanupPending, isTrue);
    },
  );

  test('unreadable metadata uses safe disabled defaults', () async {
    await database
        .into(database.appMetadata)
        .insert(
          AppMetadataCompanion.insert(
            key: 'backup.automatic.state',
            value: '{broken',
          ),
        );
    final state = await store.read();
    expect(state.settings.enabled, isFalse);
    expect(state.settings.intervalDays, 7);
    expect(state.settings.maxBackups, 10);
  });
}
