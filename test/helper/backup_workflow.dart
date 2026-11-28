import 'dart:io';

import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_package_codec.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/infrastructure/data_management/backup/file_backup_package_store.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';

Future<BackupManifest> writeBackup(
  BackupService service,
  Directory directory, {
  DateTime? createdAt,
}) async {
  final package = await service.export(createdAt: createdAt);
  await const FileBackupPackageStore().write(directory, package);
  return package.manifest;
}

Future<BackupContent> readBackupContent(Directory directory) async =>
    BackupPackageCodec.decode(
      await const FileBackupPackageStore().read(directory),
    );

Future<BackupDiff> compareBackup(
  BackupService service,
  Directory directory,
) async {
  final plan = await prepareBackupRestore(service, directory);
  try {
    return plan.diff;
  } finally {
    await plan.close();
  }
}

Future<RestorePlan> prepareBackupRestore(
  BackupService service,
  Directory directory,
) async => service.prepareRestore(
  await const FileBackupPackageStore().read(directory),
);

Future<BackupDiff> restoreBackup(
  BackupService service,
  Directory directory,
) async => service.restore(await prepareBackupRestore(service, directory));

Future<void> replaceBackupSnapshot(
  DriftBackupGateway gateway,
  BackupSnapshot snapshot,
) async {
  final replacement = await gateway.prepareSnapshot(snapshot);
  await gateway.database.transaction(
    () => replacement.apply({...BackupTables.all, BackupTables.preferences}),
  );
}

/// Used only with in-memory ports; transaction guarantees use Drift in tests.
class DirectTransactionRunner implements TransactionRunner {
  const DirectTransactionRunner();
  @override
  Future<T> run<T>(Future<T> Function() body) => body();
}

class MemoryBackupGateway implements BackupSnapshotGateway {
  MemoryBackupGateway(this.snapshot, {this.schemaVersion = 61});
  BackupSnapshot snapshot;
  int replaceCount = 0;
  int prepareCount = 0;
  @override
  final int schemaVersion;
  @override
  Future<BackupSnapshot> readSnapshot() async => snapshot;
  @override
  Future<BackupSnapshotReplacement> prepareSnapshot(
    BackupSnapshot snapshot,
  ) async {
    prepareCount++;
    return _MemoryReplacement(this, snapshot);
  }
}

class _MemoryReplacement implements BackupSnapshotReplacement {
  const _MemoryReplacement(this.gateway, this.snapshot);
  final MemoryBackupGateway gateway;
  @override
  final BackupSnapshot snapshot;
  @override
  Future<void> apply(Set<String> tables) async {
    gateway.replaceCount++;
    gateway.snapshot = gateway.snapshot.copyWith(
      tables: {
        ...gateway.snapshot.tables,
        for (final table in tables)
          if (table != BackupTables.preferences) table: snapshot.rows(table),
      },
      preferences: tables.contains(BackupTables.preferences)
          ? snapshot.preferences
          : gateway.snapshot.preferences,
    );
  }
}
