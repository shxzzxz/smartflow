import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';

import '../../../app/business_icon_provider.dart';
import '../../../app/provider.dart';
import '../../../application/data_management/backup/backup_archive.dart';
import '../../../application/data_management/backup/backup_models.dart';
import '../../../application/data_management/backup/backup_service.dart';
import '../../../application/data_management/backup/automatic_backup_models.dart';
import '../../../application/data_management/backup/command/automatic_backup_service.dart';
import '../../../core/error/app_exception.dart';
import '../../shared/view_model/ui_action_outcome.dart';

final _logger = Logger('feature.profile.backup');

class BackupPageState {
  const BackupPageState({
    this.busy = false,
    this.message,
    this.error,
    this.automatic,
    this.automaticLoading = true,
    this.automaticError,
  });

  final bool busy;
  final String? message;
  final UiError? error;
  final AutomaticBackupStatus? automatic;
  final bool automaticLoading;
  final UiError? automaticError;

  bool get working => busy || (automatic?.running ?? false);

  BackupPageState copyWith({
    bool? busy,
    Object? message = _unset,
    Object? error = _unset,
    AutomaticBackupStatus? automatic,
    bool? automaticLoading,
    Object? automaticError = _unset,
  }) {
    return BackupPageState(
      busy: busy ?? this.busy,
      message: identical(message, _unset) ? this.message : message as String?,
      error: identical(error, _unset) ? this.error : error as UiError?,
      automatic: automatic ?? this.automatic,
      automaticLoading: automaticLoading ?? this.automaticLoading,
      automaticError: identical(automaticError, _unset)
          ? this.automaticError
          : automaticError as UiError?,
    );
  }
}

const _unset = Object();

class BackupViewModel extends Notifier<BackupPageState> {
  static String? automaticNumberError(String? text) {
    final value = int.tryParse(text ?? '');
    return value == null || value < 1 ? '请输入大于 0 的整数' : null;
  }

  late BackupService _service;
  late BackupArchivePort _archive;
  late AutomaticBackupService _automatic;
  int _automaticLoadRevision = 0;
  Future<void>? _automaticReload;

  @override
  BackupPageState build() {
    _service = ref.watch(backupServiceProvider);
    _archive = ref.watch(backupArchivePortProvider);
    _automatic = ref.watch(automaticBackupServiceProvider);
    final subscription = _automatic.changes.listen(
      (_) => unawaited(reloadAutomatic(clearError: true)),
    );
    ref.onDispose(() {
      ++_automaticLoadRevision;
      subscription.cancel();
    });
    scheduleMicrotask(() {
      if (ref.mounted) unawaited(reloadAutomatic());
    });
    return const BackupPageState();
  }

  Future<void> reloadAutomatic({bool clearError = false}) {
    final pending = _loadAutomatic(clearError: clearError);
    _automaticReload = pending;
    return pending;
  }

  Future<void> _loadAutomatic({required bool clearError}) async {
    if (!ref.mounted) return;
    final revision = ++_automaticLoadRevision;
    final automatic = _automatic;
    final outcome = await _guard(
      'Load automatic backup history',
      automatic.status,
    );
    if (!ref.mounted || revision != _automaticLoadRevision) return;
    if (outcome is UiActionSuccess<AutomaticBackupStatus>) {
      _set(
        state.copyWith(
          automatic: outcome.value,
          automaticLoading: false,
          automaticError: clearError ? null : state.automaticError,
        ),
      );
    } else if (outcome is UiActionFailure<AutomaticBackupStatus>) {
      _set(
        state.copyWith(automaticLoading: false, automaticError: outcome.error),
      );
    }
  }

  Future<UiActionOutcome<void>> setAutomaticEnabled(bool enabled) =>
      _automaticAction('Change automatic backup', () async {
        if (enabled) {
          await _automatic.enable();
        } else {
          await _automatic.disable();
        }
      });

  Future<UiActionOutcome<void>> changeAutomaticDirectory() => _automaticAction(
    'Change automatic backup directory',
    _automatic.changeDirectory,
  );

  Future<UiActionOutcome<void>> configureAutomatic({
    required int intervalDays,
    required int maxBackups,
  }) => _automaticAction(
    'Configure automatic backup',
    () => _automatic.configure(
      intervalDays: intervalDays,
      maxBackups: maxBackups,
    ),
  );

  Future<UiActionOutcome<void>> _automaticAction(
    String operation,
    Future<void> Function() action,
  ) async {
    if (state.working) return const UiActionOutcome.failure(UiError.unknown());
    _set(
      state.copyWith(
        busy: true,
        automaticError: null,
        error: null,
        message: null,
      ),
    );
    try {
      final outcome = await _guard(operation, action);
      if (ref.mounted && outcome is UiActionFailure<void>) {
        _set(state.copyWith(automaticError: outcome.error));
      }
      await reloadAutomatic();
      // A service event may supersede that load. Finish with the latest view state.
      while (ref.mounted) {
        final pending = _automaticReload;
        await pending;
        if (identical(pending, _automaticReload)) break;
      }
      return outcome;
    } finally {
      if (ref.mounted) _set(state.copyWith(busy: false));
    }
  }

  Future<UiActionOutcome<void>> export() async {
    if (state.busy) return const UiActionOutcome.failure(UiError.unknown());
    _set(state.copyWith(busy: true, message: null, error: null));
    try {
      final outcome = await _guard('Backup export', () async {
        final package = await _service.export();
        return await _archive.save(package) ? package.manifest : null;
      });
      if (outcome is UiActionSuccess<BackupManifest?> &&
          outcome.value != null) {
        _set(
          state.copyWith(
            message:
                '备份已导出，共 '
                '${outcome.value!.files.length + outcome.value!.assetFiles.length} '
                '个文件。',
          ),
        );
      } else if (outcome is UiActionFailure<BackupManifest?>) {
        _set(state.copyWith(error: outcome.error));
      }
      return outcome.mapVoid();
    } finally {
      _set(state.copyWith(busy: false));
    }
  }

  Future<UiActionOutcome<RestorePlan?>> prepareRestore() async {
    return _prepareRestore(_archive.pick);
  }

  Future<UiActionOutcome<RestorePlan?>> prepareAutomaticRestore(
    AutomaticBackupEntry entry,
  ) => _prepareRestore(() => _automatic.readBackup(entry));

  Future<UiActionOutcome<RestorePlan?>> _prepareRestore(
    Future<BackupPackage?> Function() read,
  ) async {
    if (state.busy) return const UiActionOutcome.success(null);
    _set(state.copyWith(busy: true, message: null, error: null));
    try {
      final outcome = await _guard('Prepare backup restore', () async {
        final package = await read();
        return package == null ? null : await _service.prepareRestore(package);
      });
      if (outcome is UiActionFailure<RestorePlan?>) {
        _set(state.copyWith(error: outcome.error));
      }
      return outcome;
    } finally {
      _set(state.copyWith(busy: false));
    }
  }

  Future<UiActionOutcome<BackupDiff>> restore(RestorePlan plan) async {
    _set(state.copyWith(busy: true, message: null, error: null));
    try {
      final outcome = await _guard(
        'Restore backup',
        () => _service.restore(plan),
      );
      if (outcome is UiActionSuccess<BackupDiff>) {
        _set(state.copyWith(message: '恢复完成。${outcome.value.summary}'));
        ref.read(appDataRefreshProvider).refresh();
        try {
          await ref.read(businessIconRegistryProvider.notifier).reload();
        } on Exception catch (error, stackTrace) {
          _logger.warning(
            'Backup restored but user icons could not be reloaded.',
            error,
            stackTrace,
          );
        }
      } else if (outcome is UiActionFailure<BackupDiff>) {
        _set(state.copyWith(error: outcome.error));
      }
      return outcome;
    } finally {
      _set(state.copyWith(busy: false));
    }
  }

  void _set(BackupPageState next) {
    if (ref.mounted) state = next;
  }

  Future<UiActionOutcome<T>> _guard<T>(
    String operation,
    Future<T> Function() action,
  ) async {
    try {
      return UiActionOutcome.success(await action());
    } on BackupValidationException catch (error, stackTrace) {
      _logger.warning('$operation failed [backup.invalid].', error, stackTrace);
      return const UiActionOutcome.failure(
        UiError(code: 'backup.invalid', message: '备份数据校验失败，请查看日志了解原因。'),
      );
    } on FormatException catch (error, stackTrace) {
      _logger.warning('$operation failed [backup.invalid].', error, stackTrace);
      return const UiActionOutcome.failure(
        UiError(code: 'backup.invalid', message: '备份数据格式无效，请查看日志了解原因。'),
      );
    } on AppException catch (error, stackTrace) {
      _logger.log(
        error is InfrastructureException ? Level.SEVERE : Level.WARNING,
        '$operation failed [${error.code}].',
        error.cause ?? error,
        error.stackTrace ?? stackTrace,
      );
      return UiActionOutcome.failure(UiError.fromException(error));
    } on Exception catch (error, stackTrace) {
      _logger.severe('$operation failed unexpectedly.', error, stackTrace);
      return const UiActionOutcome.failure(UiError.unknown());
    }
  }
}

extension<T> on UiActionOutcome<T> {
  UiActionOutcome<void> mapVoid() {
    if (this is UiActionFailure<T>) {
      return UiActionOutcome.failure((this as UiActionFailure<T>).error);
    }
    return const UiActionOutcome.success(null);
  }
}

final backupViewModelProvider =
    NotifierProvider<BackupViewModel, BackupPageState>(BackupViewModel.new);
