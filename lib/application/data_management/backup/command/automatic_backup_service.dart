import 'dart:async';

import 'package:logging/logging.dart';

import '../../../../core/error/app_exception.dart';
import '../automatic_backup_models.dart';
import '../backup_models.dart';
import '../backup_service.dart';
import '../port/automatic_backup_state_store.dart';
import '../port/automatic_backup_storage.dart';

/// Shared across binding refreshes so old and new task instances cannot overlap.
class AutomaticBackupCoordinator {
  Future<void> _tail = Future<void>.value();

  Future<T> run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}

class AutomaticBackupService {
  AutomaticBackupService({
    required BackupService backup,
    required AutomaticBackupStateStore stateStore,
    required AutomaticBackupStorage storage,
    AutomaticBackupCoordinator? coordinator,
    DateTime Function()? clock,
  }) : _backup = backup,
       _stateStore = stateStore,
       _storage = storage,
       _coordinator = coordinator ?? AutomaticBackupCoordinator(),
       _clock = clock ?? DateTime.now;

  final BackupService _backup;
  final AutomaticBackupStateStore _stateStore;
  final AutomaticBackupStorage _storage;
  final AutomaticBackupCoordinator _coordinator;
  final DateTime Function() _clock;
  final _changes = StreamController<void>.broadcast();
  bool _running = false;
  AutomaticBackupFailure? _failure;

  Stream<void> get changes => _changes.stream;

  Future<void> close() => _changes.close();

  void _notify() {
    if (!_changes.isClosed) _changes.add(null);
  }

  Future<AutomaticBackupStatus> status() async {
    final state = await _stateStore.read();
    var failure = _failure;
    List<AutomaticBackupEntry> entries = const [];
    if (state.settings.directory case final directory?) {
      try {
        entries = await _storage.list(directory);
      } on Exception catch (error, stackTrace) {
        Logger(
          'application.backup.automatic',
        ).warning('Cannot read automatic backup history.', error, stackTrace);
        failure = AutomaticBackupFailure.fromException(error);
      }
    }
    if (failure == null && state.cleanupPending && !_running) {
      failure = AutomaticBackupFailure(
        code: AutomaticBackupErrorCode.cleanupFailed.code,
        message: AutomaticBackupErrorCode.cleanupFailed.defaultMessage,
      );
    }
    return AutomaticBackupStatus(
      state: state,
      backups: List.unmodifiable(entries),
      running: _running,
      failure: failure,
    );
  }

  Future<DateTime?> nextCheckAt() async {
    final state = await _stateStore.read();
    if (!state.settings.enabled) return null;
    if (state.cleanupPending) return _clock();
    return state.nextBackupAt ?? _clock();
  }

  /// Cancellation leaves both the enabled state and the previous directory intact.
  Future<bool> enable() async {
    final directory = await _storage.pickDirectory();
    if (directory == null) return false;
    await _coordinator.run(() async {
      final state = await _stateStore.read();
      final changedDirectory =
          state.settings.directory?.location != directory.location;
      await _stateStore.save(
        state.copyWith(
          settings: state.settings.copyWith(
            enabled: true,
            directory: directory,
          ),
          resetBackupTime: changedDirectory,
          cleanupPending: changedDirectory ? false : state.cleanupPending,
        ),
      );
      _failure = null;
      _notify();
      await _runDue(now: _clock(), force: true);
    });
    return true;
  }

  Future<void> disable() => _coordinator.run(() async {
    final state = await _stateStore.read();
    await _stateStore.save(
      state.copyWith(settings: state.settings.copyWith(enabled: false)),
    );
    _failure = null;
    _notify();
  });

  Future<void> changeDirectory() async {
    final directory = await _storage.pickDirectory();
    if (directory == null) return;
    await _coordinator.run(() async {
      final state = await _stateStore.read();
      final changed = state.settings.directory?.location != directory.location;
      await _stateStore.save(
        state.copyWith(
          settings: state.settings.copyWith(directory: directory),
          resetBackupTime: changed,
          cleanupPending: changed ? false : state.cleanupPending,
        ),
      );
      _failure = null;
      _notify();
      if (state.settings.enabled) {
        await _runDue(now: _clock(), force: true);
      }
    });
  }

  Future<void> configure({
    required int intervalDays,
    required int maxBackups,
  }) => _coordinator.run(() async {
    if (intervalDays < 1 ||
        maxBackups < 1 ||
        Duration(days: intervalDays).inDays != intervalDays) {
      throw BusinessException(AutomaticBackupErrorCode.invalidSettings);
    }
    try {
      _clock().add(Duration(days: intervalDays));
    } on ArgumentError {
      throw BusinessException(AutomaticBackupErrorCode.invalidSettings);
    }
    final state = await _stateStore.read();
    await _stateStore.save(
      state.copyWith(
        settings: state.settings.copyWith(
          intervalDays: intervalDays,
          maxBackups: maxBackups,
        ),
      ),
    );
    _notify();
  });

  Future<DateTime?> runDue({DateTime? now, bool force = false}) =>
      _coordinator.run(() => _runDue(now: now ?? _clock(), force: force));

  Future<DateTime?> _runDue({
    required DateTime now,
    required bool force,
  }) async {
    var state = await _stateStore.read();
    if (!state.settings.enabled) return null;
    final directory = state.settings.directory;
    if (directory == null) {
      throw BusinessException(AutomaticBackupErrorCode.directoryRequired);
    }
    final due = state.nextBackupAt;
    final create = force || due == null || !now.isBefore(due);
    if (!create && !state.cleanupPending) return due;

    _running = true;
    _notify();
    try {
      if (create) {
        // Every due execution exports a fresh complete package, even if unchanged.
        final package = await _backup.export(createdAt: now);
        final entry = await _storage.save(directory, package);
        state = state.copyWith(
          lastSuccessfulAt: _clock().toUtc(),
          lastBackupFilename: entry.filename,
          cleanupPending: true,
        );
        // Record a completed save before pruning. Cleanup retries cannot re-export.
        await _stateStore.save(state);
      }
      if (state.cleanupPending) {
        await _cleanup(state, directory);
        state = state.copyWith(cleanupPending: false);
        await _stateStore.save(state);
      }
      _failure = null;
      return state.nextBackupAt;
    } on Exception catch (error) {
      _failure = AutomaticBackupFailure.fromException(error);
      rethrow;
    } finally {
      _running = false;
      _notify();
    }
  }

  Future<void> _cleanup(
    AutomaticBackupState state,
    AutomaticBackupDirectory directory,
  ) async {
    try {
      final entries = [...await _storage.list(directory)]
        ..sort((a, b) {
          if (a.filename == b.filename) return 0;
          // Keep the latest completed save even if the device clock moved back.
          if (a.filename == state.lastBackupFilename) return -1;
          if (b.filename == state.lastBackupFilename) return 1;
          final time = b.createdAt.compareTo(a.createdAt);
          return time != 0 ? time : b.filename.compareTo(a.filename);
        });
      for (final entry in entries.skip(state.settings.maxBackups)) {
        await _storage.delete(directory, entry);
      }
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        AutomaticBackupErrorCode.cleanupFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  Future<BackupPackage> readBackup(AutomaticBackupEntry entry) =>
      _coordinator.run(() async {
        final state = await _stateStore.read();
        final directory = state.settings.directory;
        if (directory == null) {
          throw BusinessException(AutomaticBackupErrorCode.directoryRequired);
        }
        return _storage.read(directory, entry);
      });
}
