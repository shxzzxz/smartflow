import '../automatic_backup_models.dart';

abstract interface class AutomaticBackupStateStore {
  Future<AutomaticBackupState> read();

  Future<void> save(AutomaticBackupState state);
}
