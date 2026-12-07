import 'package:smartflow/core/money/currency.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:smartflow/application/data_management/backup/automatic_backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_package_codec.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/application/data_management/backup/command/automatic_backup_service.dart';
import 'package:smartflow/application/data_management/backup/port/automatic_backup_state_store.dart';
import 'package:smartflow/application/data_management/backup/port/automatic_backup_storage.dart';
import 'package:smartflow/application/data_management/task/automatic_backup_task.dart';
import 'package:smartflow/application/shared/task/app_task.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/infrastructure/data_management/backup/backup_zip_codec.dart';
import 'package:smartflow/infrastructure/data_management/backup/platform_automatic_backup_storage.dart';

import '../../../helper/backup_snapshot.dart';
import '../../../helper/backup_workflow.dart';

void main() {
  late _Fixture f;
  setUp(() async => f = await _Fixture.create());
  tearDown(() async {
    await f.service.close();
    await f.root.delete(recursive: true);
  });

  test(
    'enabling saves immediately with seven-day and ten-file defaults',
    () async {
      expect(await f.service.enable(), isTrue);
      final status = await f.service.status();
      expect(status.state.settings.enabled, isTrue);
      expect(status.state.settings.intervalDays, 7);
      expect(status.state.settings.maxBackups, 10);
      expect(status.state.lastSuccessfulAt, f.now);
      expect(status.state.nextBackupAt, DateTime.utc(2026, 1, 8, 12));
      expect(status.backups, hasLength(1));
      expect(status.state.cleanupPending, isFalse);
    },
  );

  test(
    'an unchanged snapshot is backed up again at the exact interval',
    () async {
      await f.service.enable();
      final first = (await f.entries()).single;
      f.now = DateTime.utc(2026, 1, 8, 11, 59, 59);
      await f.service.runDue();
      expect(await f.entries(), hasLength(1));
      f.now = DateTime.utc(2026, 1, 8, 12);
      await f.service.runDue();
      final entries = await f.entries();
      expect(entries, hasLength(2));
      final before = await f.service.readBackup(first);
      final after = await f.service.readBackup(entries.first);
      expect(after.manifest.backupId, isNot(before.manifest.backupId));
      expect(
        BackupDiff.compare(
          BackupPackageCodec.decode(before).snapshot,
          BackupPackageCodec.decode(after).snapshot,
        ).isNoop,
        isTrue,
      );
    },
  );

  test(
    'opening on day ten creates one current snapshot and resets the interval',
    () async {
      await f.service.enable();
      f.now = DateTime.utc(2026, 1, 11, 12);
      await f.service.runDue();
      await f.service.runDue();
      final status = await f.service.status();
      expect(status.backups, hasLength(2));
      expect(status.backups.first.createdAt, f.now);
      expect(status.state.nextBackupAt, DateTime.utc(2026, 1, 18, 12));
    },
  );

  test(
    'a long inactive period preserves old history under the count limit',
    () async {
      await f.service.enable();
      final first = (await f.entries()).single.filename;
      f.now = DateTime.utc(2026, 11, 1, 12);
      await f.service.runDue();
      expect(await f.entries(), hasLength(2));
      expect(
        (await f.entries()).map((entry) => entry.filename),
        contains(first),
      );
    },
  );

  test('the successful-save watermark survives service recreation', () async {
    await f.service.enable();
    final recreated = f.newService();
    addTearDown(recreated.close);
    f.now = DateTime.utc(2026, 1, 7, 12);
    await recreated.runDue();
    expect(f.storage.saveAttempts, 1);
    f.now = DateTime.utc(2026, 1, 8, 12);
    await recreated.runDue();
    expect(f.storage.saveAttempts, 2);
  });

  test(
    'manual export neither advances scheduling nor enters cleanup',
    () async {
      await f.service.enable();
      final firstTime = f.stateStore.state.lastSuccessfulAt;
      f.now = DateTime.utc(2026, 1, 4, 12);
      final manual = await f.backup.export(createdAt: f.now);
      final bytes = const BackupZipCodec().encode(manual);
      final manualFile = File(
        p.join(f.root.path, 'smartflow-backup-manual.zip'),
      );
      await manualFile.writeAsBytes(bytes);
      final copiedManual = File(
        p.join(
          f.root.path,
          PlatformAutomaticBackupStorage.folderName,
          'manual-copy.zip',
        ),
      );
      await copiedManual.writeAsBytes(bytes);
      expect(f.stateStore.state.lastSuccessfulAt, firstTime);
      expect(await f.entries(), hasLength(1));
      await f.service.configure(intervalDays: 7, maxBackups: 1);
      f.now = DateTime.utc(2026, 1, 8, 12);
      await f.service.runDue();
      expect(await f.entries(), hasLength(1));
      expect(await manualFile.readAsBytes(), bytes);
      expect(await copiedManual.readAsBytes(), bytes);
    },
  );

  test(
    'changing the count only prunes after another successful save',
    () async {
      await f.service.enable();
      f.now = DateTime.utc(2026, 1, 8, 12);
      await f.service.runDue();
      final second = (await f.entries()).first.filename;
      await f.service.configure(intervalDays: 7, maxBackups: 2);
      expect(await f.entries(), hasLength(2));
      f.now = DateTime.utc(2026, 1, 15, 12);
      await f.service.runDue();
      final remaining = await f.entries();
      expect(remaining, hasLength(2));
      expect(remaining.map((entry) => entry.filename), contains(second));
      expect(remaining.first.createdAt, f.now);
    },
  );

  test(
    'save failure keeps the successful time and all previous backups',
    () async {
      await f.service.enable();
      final previous = f.stateStore.state.lastSuccessfulAt;
      final previousName = (await f.entries()).single.filename;
      await f.service.configure(intervalDays: 7, maxBackups: 1);
      f.now = DateTime.utc(2026, 1, 8, 12);
      f.storage.failSave = true;
      await expectLater(
        f.service.runDue(),
        throwsA(isA<InfrastructureException>()),
      );
      expect(f.stateStore.state.lastSuccessfulAt, previous);
      expect((await f.entries()).single.filename, previousName);
      expect(f.storage.deleteAttempts, 0);
      expect(
        (await f.service.status()).failure?.code,
        AutomaticBackupErrorCode.writeFailed.code,
      );
      f.storage.failSave = false;
      await f.service.runDue();
      expect(f.stateStore.state.lastSuccessfulAt, f.now);
      expect((await f.service.status()).failure, isNull);
    },
  );

  test(
    'cleanup failure keeps the new backup and retries without re-exporting',
    () async {
      await f.service.enable();
      await f.service.configure(intervalDays: 7, maxBackups: 1);
      f.now = DateTime.utc(2026, 1, 8, 12);
      f.storage.failDelete = true;
      final task = AutomaticBackupTask(f.service);
      expect((await task.run(f.now)).outcome, AppTaskOutcome.retryLater);
      expect(await f.entries(), hasLength(2));
      expect(f.stateStore.state.lastSuccessfulAt, f.now);
      expect(f.stateStore.state.cleanupPending, isTrue);
      expect((await f.service.status()).failure?.isCleanup, isTrue);
      final saves = f.storage.saveAttempts;
      f.storage.failDelete = false;
      f.now = DateTime.utc(2026, 1, 8, 12, 15);
      expect((await task.run(f.now)).outcome, AppTaskOutcome.completed);
      expect(f.storage.saveAttempts, saves);
      expect(await f.entries(), hasLength(1));
      expect(f.stateStore.state.cleanupPending, isFalse);
    },
  );

  test('overlapping task instances share a single due backup', () async {
    f.stateStore.state = AutomaticBackupState(
      settings: AutomaticBackupSettings(enabled: true, directory: f.directory),
    );
    final recreated = f.newService();
    addTearDown(recreated.close);
    f.storage.started = Completer<void>();
    f.storage.release = Completer<void>();
    final first = f.service.runDue();
    await f.storage.started!.future;
    final second = recreated.runDue();
    f.storage.release!.complete();
    await Future.wait([first, second]);
    expect(f.storage.saveAttempts, 1);
    expect(f.storage.maxConcurrentSaves, 1);
    expect(await f.entries(), hasLength(1));
  });

  test(
    'directory selection cancellation does not enable or erase history',
    () async {
      f.storage.selection = null;
      expect(await f.service.enable(), isFalse);
      expect(f.stateStore.state.settings.enabled, isFalse);
      expect(f.storage.saveAttempts, 0);
      f.storage.selection = f.directory;
      await f.service.enable();
      final previous = f.stateStore.state;
      f.storage.selection = null;
      await f.service.changeDirectory();
      expect(f.stateStore.state, same(previous));
      expect(await f.entries(), hasLength(1));
    },
  );

  test('turning off automatic backup retains its files', () async {
    await f.service.enable();
    await f.service.disable();
    f.now = DateTime.utc(2027, 1, 1);
    expect(await f.service.runDue(), isNull);
    expect(await f.service.nextCheckAt(), isNull);
    expect(await f.entries(), hasLength(1));
  });

  test(
    'changing directory saves there immediately and retains the old folder',
    () async {
      await f.service.enable();
      final oldEntries = await f.entries();
      final next = await Directory(p.join(f.root.path, 'another')).create();
      f.storage.selection = AutomaticBackupDirectory(
        location: next.path,
        label: 'another',
      );
      f.now = DateTime.utc(2026, 1, 2);
      await f.service.changeDirectory();
      expect(f.stateStore.state.settings.directory?.location, next.path);
      expect(await f.storage.list(f.storage.selection!), hasLength(1));
      expect((await f.entries()).single.filename, oldEntries.single.filename);
      expect(f.stateStore.state.lastSuccessfulAt, f.now);
    },
  );

  test(
    'clock rollback cannot prune the most recently completed backup',
    () async {
      await f.service.enable();
      await f.service.configure(intervalDays: 7, maxBackups: 1);
      f.now = DateTime.utc(2025, 12, 31, 12);
      await f.service.runDue(force: true);
      expect((await f.entries()).single.createdAt, f.now);
      expect(
        (await f.entries()).single.filename,
        f.stateStore.state.lastBackupFilename,
      );
    },
  );

  test('automatic files use the same prepared restore workflow', () async {
    await f.service.enable();
    final entry = (await f.entries()).single;
    f.gateway.snapshot = f.gateway.snapshot.copyWith(
      preferences: {'settings.test_value': 'changed'},
    );
    final plan = await f.backup.prepareRestore(
      await f.service.readBackup(entry),
    );
    expect(plan.diff.isNoop, isFalse);
    await f.backup.restore(plan);
    expect(f.gateway.snapshot.preferences, isEmpty);
  });

  test(
    'invalid settings are rejected without changing the stored defaults',
    () async {
      for (final value in [0, -1]) {
        await expectLater(
          f.service.configure(intervalDays: value, maxBackups: 10),
          throwsA(isA<BusinessException>()),
        );
        await expectLater(
          f.service.configure(intervalDays: 7, maxBackups: value),
          throwsA(isA<BusinessException>()),
        );
      }
      expect(f.stateStore.state.settings.intervalDays, 7);
      expect(f.stateStore.state.settings.maxBackups, 10);
    },
  );
  test(
    'a backup is fully read before a concurrent cleanup can remove it',
    () async {
      await f.service.enable();
      final original = (await f.entries()).single;
      await f.service.configure(intervalDays: 7, maxBackups: 1);
      f.storage.readStarted = Completer<void>();
      f.storage.readRelease = Completer<void>();
      final reading = f.service.readBackup(original);
      await f.storage.readStarted!.future;
      f.now = DateTime.utc(2026, 1, 8, 12);
      final creating = f.service.runDue();
      expect(f.storage.saveAttempts, 1);
      f.storage.readRelease!.complete();
      final package = await reading;
      expect(package.manifest.createdAt, original.createdAt);
      await creating;
      expect(await f.entries(), hasLength(1));
      expect((await f.entries()).single.filename, isNot(original.filename));
    },
  );
}

class _Fixture {
  _Fixture(this.root) {
    directory = AutomaticBackupDirectory(location: root.path, label: 'backups');
    gateway = MemoryBackupGateway(createBackupSnapshot());
    backup = BackupService(
      baseCurrency: Currency.cny,
      gateway: gateway,
      transactionRunner: const DirectTransactionRunner(),
    );
    storage = _ControlledStorage(
      PlatformAutomaticBackupStorage(android: false),
      directory,
    );
    service = newService();
  }

  static Future<_Fixture> create() async => _Fixture(
    await Directory.systemTemp.createTemp('smartflow-automatic-backup-test-'),
  );

  final Directory root;
  final stateStore = _MemoryStateStore();
  final coordinator = AutomaticBackupCoordinator();
  DateTime now = DateTime.utc(2026, 1, 1, 12);
  late final AutomaticBackupDirectory directory;
  late final MemoryBackupGateway gateway;
  late final BackupService backup;
  late final _ControlledStorage storage;
  late final AutomaticBackupService service;

  AutomaticBackupService newService() => AutomaticBackupService(
    backup: backup,
    stateStore: stateStore,
    storage: storage,
    coordinator: coordinator,
    clock: () => now,
  );

  Future<List<AutomaticBackupEntry>> entries() => storage.list(directory);
}

class _MemoryStateStore implements AutomaticBackupStateStore {
  AutomaticBackupState state = const AutomaticBackupState();
  @override
  Future<AutomaticBackupState> read() async => state;
  @override
  Future<void> save(AutomaticBackupState state) async => this.state = state;
}

class _ControlledStorage implements AutomaticBackupStorage {
  _ControlledStorage(this.delegate, this.selection);
  final AutomaticBackupStorage delegate;
  AutomaticBackupDirectory? selection;
  bool failSave = false;
  bool failDelete = false;
  int saveAttempts = 0;
  int deleteAttempts = 0;
  int _concurrentSaves = 0;
  int maxConcurrentSaves = 0;
  Completer<void>? started;
  Completer<void>? release;
  Completer<void>? readStarted;
  Completer<void>? readRelease;

  @override
  Future<AutomaticBackupDirectory?> pickDirectory() async => selection;

  @override
  Future<AutomaticBackupEntry> save(
    AutomaticBackupDirectory directory,
    BackupPackage package,
  ) async {
    saveAttempts++;
    _concurrentSaves++;
    if (_concurrentSaves > maxConcurrentSaves) {
      maxConcurrentSaves = _concurrentSaves;
    }
    try {
      if (started != null && !started!.isCompleted) started!.complete();
      await release?.future;
      if (failSave) {
        throw InfrastructureException(AutomaticBackupErrorCode.writeFailed);
      }
      return await delegate.save(directory, package);
    } finally {
      _concurrentSaves--;
    }
  }

  @override
  Future<List<AutomaticBackupEntry>> list(AutomaticBackupDirectory directory) =>
      delegate.list(directory);

  @override
  Future<BackupPackage> read(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  ) async {
    if (readStarted != null && !readStarted!.isCompleted) {
      readStarted!.complete();
    }
    await readRelease?.future;
    return delegate.read(directory, entry);
  }

  @override
  Future<void> delete(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  ) async {
    deleteAttempts++;
    if (failDelete) {
      throw InfrastructureException(AutomaticBackupErrorCode.cleanupFailed);
    }
    await delegate.delete(directory, entry);
  }
}
