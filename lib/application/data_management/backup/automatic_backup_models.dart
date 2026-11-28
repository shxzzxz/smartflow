import '../../../core/error/app_error_code.dart';
import '../../../core/error/app_exception.dart';

enum AutomaticBackupErrorCode implements AppErrorCode {
  invalidSettings('backup.automatic.invalid_settings', '备份间隔天数和保留数量必须是正整数。'),
  directoryRequired('backup.automatic.directory_required', '请先选择自动备份的保存目录。'),
  pickFailed('infra.backup.automatic.pick_failed', '无法选择备份目录，请稍后重试。'),
  directoryUnavailable(
    'infra.backup.automatic.directory_unavailable',
    '无法访问备份目录，请重新选择目录并授权。',
  ),
  writeFailed('infra.backup.automatic.write_failed', '自动备份保存失败，请重试或选择其他目录。'),
  readFailed('infra.backup.automatic.read_failed', '无法读取自动备份，请重试或选择其他备份。'),
  cleanupFailed(
    'infra.backup.automatic.cleanup_failed',
    '备份已保存，但旧备份清理失败，将稍后重试。',
  );

  const AutomaticBackupErrorCode(this.code, this.defaultMessage);

  @override
  final String code;
  @override
  final String defaultMessage;
}

class AutomaticBackupDirectory {
  const AutomaticBackupDirectory({required this.location, required this.label});

  /// A filesystem path or a persisted Android document-tree URI.
  final String location;
  final String label;
}

class AutomaticBackupSettings {
  const AutomaticBackupSettings({
    this.enabled = false,
    this.intervalDays = 7,
    this.maxBackups = 10,
    this.directory,
  });

  final bool enabled;
  final int intervalDays;
  final int maxBackups;
  final AutomaticBackupDirectory? directory;

  AutomaticBackupSettings copyWith({
    bool? enabled,
    int? intervalDays,
    int? maxBackups,
    AutomaticBackupDirectory? directory,
  }) => AutomaticBackupSettings(
    enabled: enabled ?? this.enabled,
    intervalDays: intervalDays ?? this.intervalDays,
    maxBackups: maxBackups ?? this.maxBackups,
    directory: directory ?? this.directory,
  );
}

/// Device-local state, excluded from portable user preferences.
class AutomaticBackupState {
  const AutomaticBackupState({
    this.settings = const AutomaticBackupSettings(),
    this.lastSuccessfulAt,
    this.lastBackupFilename,
    this.cleanupPending = false,
  });

  final AutomaticBackupSettings settings;
  final DateTime? lastSuccessfulAt;
  final String? lastBackupFilename;
  final bool cleanupPending;

  DateTime? get nextBackupAt => settings.enabled
      ? lastSuccessfulAt?.add(Duration(days: settings.intervalDays))
      : null;

  AutomaticBackupState copyWith({
    AutomaticBackupSettings? settings,
    DateTime? lastSuccessfulAt,
    String? lastBackupFilename,
    bool? cleanupPending,
    bool resetBackupTime = false,
  }) => AutomaticBackupState(
    settings: settings ?? this.settings,
    lastSuccessfulAt: resetBackupTime
        ? null
        : lastSuccessfulAt ?? this.lastSuccessfulAt,
    lastBackupFilename: resetBackupTime
        ? null
        : lastBackupFilename ?? this.lastBackupFilename,
    cleanupPending: cleanupPending ?? this.cleanupPending,
  );
}

class AutomaticBackupEntry {
  const AutomaticBackupEntry({
    required this.filename,
    required this.createdAt,
    required this.byteCount,
  });

  final String filename;
  final DateTime createdAt;
  final int byteCount;
}

class AutomaticBackupFailure {
  const AutomaticBackupFailure({required this.code, required this.message});

  factory AutomaticBackupFailure.fromException(Exception error) =>
      error is AppException
      ? AutomaticBackupFailure(code: error.code, message: error.message)
      : const AutomaticBackupFailure(
          code: 'backup.automatic.failed',
          message: '自动备份失败，请稍后重试或重新选择目录。',
        );

  final String code;
  final String message;

  bool get isCleanup => code == AutomaticBackupErrorCode.cleanupFailed.code;
}

class AutomaticBackupStatus {
  const AutomaticBackupStatus({
    required this.state,
    this.backups = const [],
    this.running = false,
    this.failure,
  });

  final AutomaticBackupState state;
  final List<AutomaticBackupEntry> backups;
  final bool running;
  final AutomaticBackupFailure? failure;
}
