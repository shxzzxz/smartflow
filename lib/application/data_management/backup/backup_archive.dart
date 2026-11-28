import 'backup_models.dart';

/// ZIP selection and saving; logical data preparation belongs to BackupService.
abstract interface class BackupArchivePort {
  Future<bool> save(BackupPackage package);

  Future<BackupPackage?> pick();
}
