import '../../../helper/backup_workflow.dart';
import '../../../helper/backup_snapshot.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/data_management/backup/backup_archive.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/core/error/app_error_code.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/feature/profile/view_model/backup_view_model.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';

void main() {
  test('maps infrastructure failures to their stable UI error', () async {
    final container = ProviderContainer(
      overrides: [
        backupServiceProvider.overrideWithValue(_unusedService()),
        backupArchivePortProvider.overrideWithValue(_FailingBackupArchive()),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(backupViewModelProvider.notifier);
    final outcome = await notifier.export();

    expect(outcome, isA<UiActionFailure<void>>());
    final failure = outcome as UiActionFailure<void>;
    expect(failure.error.code, 'infra.backup.write_failed');
    expect(failure.error.message, '无法保存备份，请重试或选择其他保存位置。');
    expect(container.read(backupViewModelProvider).busy, isFalse);
  });
}

BackupService _unusedService() {
  return BackupService(
    gateway: MemoryBackupGateway(createBackupSnapshot()),
    transactionRunner: const DirectTransactionRunner(),
  );
}

class _FailingBackupArchive implements BackupArchivePort {
  @override
  Future<bool> save(BackupPackage package) async {
    throw InfrastructureException(_BackupWriteFailed());
  }

  @override
  Future<BackupPackage?> pick() => throw UnimplementedError();
}

class _BackupWriteFailed implements AppErrorCode {
  @override
  String get code => 'infra.backup.write_failed';

  @override
  String get defaultMessage => '无法保存备份，请重试或选择其他保存位置。';
}
