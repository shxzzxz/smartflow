import '../../../helper/ledger_configuration_override.dart';
import 'package:smartflow/core/money/currency.dart';
import 'dart:async';

import '../../../helper/backup_workflow.dart';
import '../../../helper/backup_snapshot.dart';
import '../../../helper/test_app_database.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/data_management/backup/backup_archive.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/application/data_management/backup/automatic_backup_models.dart';
import 'package:smartflow/application/data_management/backup/command/automatic_backup_service.dart';
import 'package:smartflow/application/data_management/backup/port/automatic_backup_state_store.dart';
import 'package:smartflow/application/data_management/backup/port/automatic_backup_storage.dart';
import 'package:smartflow/core/error/app_error_code.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/feature/profile/view_model/backup_view_model.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/widget/settings/app_settings_row.dart';
import 'package:smartflow/feature/profile/page/backup_page.dart';

void main() {
  test('maps infrastructure failures to their stable UI error', () async {
    final container = ProviderContainer(
      overrides: [
        testLedgerConfigurationOverride(),
        testAppDatabaseOverride(),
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

  test(
    'custom rules and enablement update the page with the completed backup',
    () async {
      final f = _AutomaticFixture();
      addTearDown(f.dispose);
      final notifier = f.container.read(backupViewModelProvider.notifier);
      await notifier.configureAutomatic(intervalDays: 2, maxBackups: 3);
      expect(
        await notifier.setAutomaticEnabled(true),
        isA<UiActionSuccess<void>>(),
      );
      final page = f.container.read(backupViewModelProvider);
      expect(page.busy, isFalse);
      expect(page.automaticError, isNull);
      expect(page.automatic?.state.settings.enabled, isTrue);
      expect(page.automatic?.state.settings.intervalDays, 2);
      expect(page.automatic?.state.settings.maxBackups, 3);
      expect(page.automatic?.backups, hasLength(1));
      expect(page.automatic?.state.nextBackupAt, DateTime.utc(2026, 1, 3));
    },
  );

  test(
    'cancelled directory selection leaves the switch off without an error',
    () async {
      final f = _AutomaticFixture();
      addTearDown(f.dispose);
      f.storage.selection = null;
      final notifier = f.container.read(backupViewModelProvider.notifier);
      await notifier.setAutomaticEnabled(true);
      final page = f.container.read(backupViewModelProvider);
      expect(page.automatic?.state.settings.enabled, isFalse);
      expect(page.automaticError, isNull);
      expect(page.busy, isFalse);
    },
  );

  test(
    'automatic history prepares the same restore plan without the manual picker',
    () async {
      final f = _AutomaticFixture();
      addTearDown(f.dispose);
      final notifier = f.container.read(backupViewModelProvider.notifier);
      await notifier.setAutomaticEnabled(true);
      final entry = f.container
          .read(backupViewModelProvider)
          .automatic!
          .backups
          .single;
      f.gateway.snapshot = f.gateway.snapshot.copyWith(
        preferences: {'settings.test_value': 'changed'},
      );
      final outcome = await notifier.prepareAutomaticRestore(entry);
      expect(outcome, isA<UiActionSuccess<RestorePlan?>>());
      final plan = (outcome as UiActionSuccess<RestorePlan?>).value!;
      expect(plan.diff.isNoop, isFalse);
      await plan.close();
      expect(f.container.read(backupViewModelProvider).busy, isFalse);
    },
  );

  test(
    'leaving the page during a backup does not cancel the save or update disposed state',
    () async {
      final f = _AutomaticFixture();
      addTearDown(f.dispose);
      f.storage.started = Completer<void>();
      f.storage.release = Completer<void>();
      final pending = f.container
          .read(backupViewModelProvider.notifier)
          .setAutomaticEnabled(true);
      await f.storage.started!.future;
      f.disposeContainer();
      f.storage.release!.complete();
      expect(await pending, isA<UiActionSuccess<void>>());
      expect(f.stateStore.state.lastSuccessfulAt, DateTime.utc(2026, 1, 1));
      expect(f.storage.packages, hasLength(1));
    },
  );

  testWidgets(
    'custom positive rules can be edited on a narrow screen with large text',
    (tester) async {
      final f = _AutomaticFixture();
      addTearDown(f.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: f.container,
          child: MaterialApp(
            theme: SmartFlowTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: const BackupPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('备份规则'));
      await tester.tap(find.text('备份规则'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), '0');
      await tester.enterText(fields.at(1), '3');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('请输入大于 0 的整数'), findsOneWidget);
      expect(f.stateStore.state.settings.intervalDays, 7);
      await tester.enterText(fields.at(0), '2');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(f.stateStore.state.settings.intervalDays, 2);
      expect(f.stateStore.state.settings.maxBackups, 3);
      expect(find.text('每 2 天备份，保留最近 3 份'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('cancelling the directory picker leaves the visible switch off', (
    tester,
  ) async {
    final f = _AutomaticFixture();
    addTearDown(f.dispose);
    f.storage.selection = null;
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: f.container,
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const BackupPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('开启自动备份'));
    await tester.tap(find.text('开启自动备份'));
    await tester.pumpAndSettle();
    expect(f.storage.pickerCalls, 1);
    expect(
      tester
          .widget<AppSettingsSwitchRow>(find.byType(AppSettingsSwitchRow))
          .value,
      isFalse,
    );
    expect(f.container.read(backupViewModelProvider).automaticError, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

BackupService _unusedService() {
  return BackupService(
    baseCurrency: Currency.cny,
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

class _AutomaticFixture {
  final gateway = MemoryBackupGateway(createBackupSnapshot());
  final stateStore = _AutomaticStateStore();
  final storage = _AutomaticStorage();
  late final backup = BackupService(
    baseCurrency: Currency.cny,
    gateway: gateway,
    transactionRunner: const DirectTransactionRunner(),
  );
  late final service = AutomaticBackupService(
    backup: backup,
    stateStore: stateStore,
    storage: storage,
    clock: () => DateTime.utc(2026, 1, 1),
  );
  late final container = ProviderContainer(
    overrides: [
      testLedgerConfigurationOverride(),
      testAppDatabaseOverride(),
      backupServiceProvider.overrideWithValue(backup),
      automaticBackupServiceProvider.overrideWithValue(service),
      backupArchivePortProvider.overrideWithValue(_FailingBackupArchive()),
    ],
  );
  bool _containerDisposed = false;

  void disposeContainer() {
    if (_containerDisposed) return;
    _containerDisposed = true;
    container.dispose();
  }

  Future<void> dispose() async {
    disposeContainer();
    await service.close();
  }
}

class _AutomaticStateStore implements AutomaticBackupStateStore {
  AutomaticBackupState state = const AutomaticBackupState();
  @override
  Future<AutomaticBackupState> read() async => state;
  @override
  Future<void> save(AutomaticBackupState state) async => this.state = state;
}

class _AutomaticStorage implements AutomaticBackupStorage {
  AutomaticBackupDirectory? selection = const AutomaticBackupDirectory(
    location: '/automatic-test',
    label: 'Backups',
  );
  final packages = <String, BackupPackage>{};
  int pickerCalls = 0;
  Completer<void>? started;
  Completer<void>? release;

  @override
  Future<AutomaticBackupDirectory?> pickDirectory() async {
    pickerCalls++;
    return selection;
  }

  AutomaticBackupEntry _entry(String filename, BackupPackage package) =>
      AutomaticBackupEntry(
        filename: filename,
        createdAt: package.manifest.createdAt,
        byteCount: 256,
      );

  @override
  Future<AutomaticBackupEntry> save(
    AutomaticBackupDirectory directory,
    BackupPackage package,
  ) async {
    if (started != null && !started!.isCompleted) started!.complete();
    await release?.future;
    final id = package.manifest.backupId;
    final filename = 'automatic-$id.zip';
    packages[filename] = package;
    return _entry(filename, package);
  }

  @override
  Future<List<AutomaticBackupEntry>> list(
    AutomaticBackupDirectory directory,
  ) async => [
    for (final entry in packages.entries) _entry(entry.key, entry.value),
  ];

  @override
  Future<BackupPackage> read(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  ) async => packages[entry.filename]!;

  @override
  Future<void> delete(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  ) async {
    packages.remove(entry.filename);
  }
}
