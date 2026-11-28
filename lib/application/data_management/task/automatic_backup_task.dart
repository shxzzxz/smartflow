import 'package:logging/logging.dart';

import '../../../core/error/app_exception.dart';
import '../../shared/task/app_task.dart';
import '../backup/automatic_backup_models.dart';
import '../backup/command/automatic_backup_service.dart';

class AutomaticBackupTask implements AppTask {
  const AutomaticBackupTask(this._service);

  static const taskKey = 'data_management.automatic_backup';
  final AutomaticBackupService _service;

  @override
  String get key => taskKey;

  // The durable successful-save timestamp owns the actual backup interval.
  @override
  TaskRunPolicy get runPolicy => TaskRunPolicy.minInterval(Duration.zero);

  @override
  Future<AppTaskResult> run(DateTime now) async {
    try {
      return AppTaskResult.completed(
        nextCheckAt: await _service.runDue(now: now),
      );
    } on Exception catch (error, stackTrace) {
      final code = error is AppException
          ? error.code
          : 'backup.automatic.failed';
      final cleanup = code == AutomaticBackupErrorCode.cleanupFailed.code;
      Logger('application.backup.automatic').log(
        cleanup ? Level.WARNING : Level.SEVERE,
        'Automatic backup task failed ($code); it will retry.',
        error,
        stackTrace,
      );
      return const AppTaskResult.retryLater();
    }
  }
}
