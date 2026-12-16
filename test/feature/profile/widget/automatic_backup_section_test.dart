import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/automatic_backup_models.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/profile/view_model/backup_view_model.dart';
import 'package:smartflow/feature/profile/widget/automatic_backup_section.dart';

void main() {
  Future<void> open(
    WidgetTester tester,
    _BackupViewModel viewModel,
    ValueChanged<AutomaticBackupEntry> onRestore, {
    double textScale = 1,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [backupViewModelProvider.overrideWith(() => viewModel)],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: AutomaticBackupSection(onRestore: onRestore),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  }

  testWidgets(
    'records show the latest success and allow selecting the oldest backup with large text',
    (tester) async {
      final backups = [
        for (var hour = 12; hour > 0; hour--)
          AutomaticBackupEntry(
            filename: 'backup-$hour.zip',
            createdAt: DateTime(2026, 11, 28, hour),
            byteCount: 1024,
          ),
      ];
      final viewModel = _BackupViewModel(_page(backups));
      AutomaticBackupEntry? selected;
      await open(tester, viewModel, (entry) => selected = entry, textScale: 2);

      expect(find.text('2026-11-28 12:00:00'), findsOneWidget);
      expect(find.text('2026-11-28 01:00:00'), findsNothing);
      await tester.ensureVisible(find.text('备份记录'));
      await tester.tap(find.text('备份记录'));
      await tester.pumpAndSettle();
      expect(find.text('自动备份记录'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('2026-11-28 01:00:00'),
        200,
        scrollable: find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026-11-28 01:00:00'));
      await tester.pumpAndSettle();
      expect(selected, same(backups.last));
      expect(find.text('自动备份记录'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty records can be viewed and dismissed without restoring', (
    tester,
  ) async {
    final viewModel = _BackupViewModel(_page(const []));
    AutomaticBackupEntry? selected;
    await open(tester, viewModel, (entry) => selected = entry);

    expect(find.text('尚未完成自动备份'), findsOneWidget);
    expect(find.text('尚无自动备份'), findsNothing);
    await tester.tap(find.text('备份记录'));
    await tester.pumpAndSettle();
    expect(find.text('自动备份记录'), findsOneWidget);
    expect(find.text('尚无自动备份'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('自动备份记录'), findsNothing);
    expect(selected, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('open records update and prevent selection during a backup', (
    tester,
  ) async {
    final older = AutomaticBackupEntry(
      filename: 'older.zip',
      createdAt: DateTime(2026, 11, 28, 9),
      byteCount: 1024,
    );
    final latest = AutomaticBackupEntry(
      filename: 'latest.zip',
      createdAt: DateTime(2026, 11, 28, 10),
      byteCount: 2048,
    );
    final viewModel = _BackupViewModel(_page([older]));
    AutomaticBackupEntry? selected;
    await open(tester, viewModel, (entry) => selected = entry);
    await tester.tap(find.text('备份记录'));
    await tester.pumpAndSettle();

    viewModel.update(_page([older], running: true));
    await tester.pump();
    final sheet = find.byType(BottomSheet);
    final oldRecord = find.descendant(
      of: sheet,
      matching: find.text('2026-11-28 09:00:00'),
    );
    await tester.tap(oldRecord);
    await tester.pump();
    expect(selected, isNull);
    expect(find.text('自动备份记录'), findsOneWidget);

    viewModel.update(_page([latest, older]));
    await tester.pumpAndSettle();
    final latestRecord = find.descendant(
      of: sheet,
      matching: find.text('2026-11-28 10:00:00'),
    );
    expect(latestRecord, findsOneWidget);
    await tester.tap(latestRecord);
    await tester.pumpAndSettle();
    expect(selected, same(latest));
    expect(find.text('自动备份记录'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

BackupPageState _page(
  List<AutomaticBackupEntry> backups, {
  bool running = false,
}) => BackupPageState(
  automaticLoading: false,
  automatic: AutomaticBackupStatus(
    state: AutomaticBackupState(
      lastSuccessfulAt: backups.isEmpty ? null : backups.first.createdAt,
    ),
    backups: backups,
    running: running,
  ),
);

class _BackupViewModel extends BackupViewModel {
  _BackupViewModel(this.page);

  final BackupPageState page;

  @override
  BackupPageState build() => page;

  void update(BackupPageState value) => state = value;
}
