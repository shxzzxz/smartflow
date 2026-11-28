import 'dart:convert';

import 'package:drift/drift.dart' show Value;

import '../../../application/data_management/backup/automatic_backup_models.dart';
import '../../../application/data_management/backup/port/automatic_backup_state_store.dart';
import '../../database/app_database.dart';

class DriftAutomaticBackupStateStore implements AutomaticBackupStateStore {
  const DriftAutomaticBackupStateStore(this._database);

  // A restore only replaces settings.*. Directory grants and scheduling stay local.
  static const _key = 'backup.automatic.state';
  final AppDatabase _database;

  @override
  Future<AutomaticBackupState> read() async {
    final row = await (_database.select(
      _database.appMetadata,
    )..where((table) => table.key.equals(_key))).getSingleOrNull();
    if (row == null) return const AutomaticBackupState();
    final Object? decoded;
    try {
      decoded = jsonDecode(row.value);
    } on FormatException {
      return const AutomaticBackupState();
    }
    if (decoded is! Map<String, dynamic>) {
      return const AutomaticBackupState();
    }
    final directoryValue = decoded['directory'];
    AutomaticBackupDirectory? directory;
    if (directoryValue is Map<String, dynamic> &&
        directoryValue['location'] is String &&
        (directoryValue['location'] as String).isNotEmpty &&
        directoryValue['label'] is String) {
      directory = AutomaticBackupDirectory(
        location: directoryValue['location'] as String,
        label: directoryValue['label'] as String,
      );
    }
    final successfulAt = decoded['lastSuccessfulAt'];
    final filename = decoded['lastBackupFilename'];
    return AutomaticBackupState(
      settings: AutomaticBackupSettings(
        enabled: decoded['enabled'] == true && directory != null,
        intervalDays: _positiveInt(decoded['intervalDays'], 7),
        maxBackups: _positiveInt(decoded['maxBackups'], 10),
        directory: directory,
      ),
      lastSuccessfulAt: successfulAt is String
          ? DateTime.tryParse(successfulAt)?.toUtc()
          : null,
      lastBackupFilename: filename is String ? filename : null,
      cleanupPending: decoded['cleanupPending'] == true,
    );
  }

  @override
  Future<void> save(AutomaticBackupState state) async {
    final directory = state.settings.directory;
    await _database
        .into(_database.appMetadata)
        .insertOnConflictUpdate(
          AppMetadataCompanion.insert(
            key: _key,
            value: jsonEncode({
              'enabled': state.settings.enabled,
              'intervalDays': state.settings.intervalDays,
              'maxBackups': state.settings.maxBackups,
              'directory': directory == null
                  ? null
                  : {'location': directory.location, 'label': directory.label},
              'lastSuccessfulAt': state.lastSuccessfulAt
                  ?.toUtc()
                  .toIso8601String(),
              'lastBackupFilename': state.lastBackupFilename,
              'cleanupPending': state.cleanupPending,
            }),
            updatedAt: Value(DateTime.now()),
          ),
        );
  }

  int _positiveInt(Object? value, int fallback) =>
      value is int && value > 0 ? value : fallback;
}
