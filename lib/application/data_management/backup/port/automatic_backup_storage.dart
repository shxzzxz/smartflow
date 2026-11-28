import '../automatic_backup_models.dart';
import '../backup_models.dart';

/// Only files owned by the automatic channel are listed, read, or removed.
abstract interface class AutomaticBackupStorage {
  Future<AutomaticBackupDirectory?> pickDirectory();

  Future<AutomaticBackupEntry> save(
    AutomaticBackupDirectory directory,
    BackupPackage package,
  );

  Future<List<AutomaticBackupEntry>> list(AutomaticBackupDirectory directory);

  Future<BackupPackage> read(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  );

  Future<void> delete(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  );
}
