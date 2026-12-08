import 'package:smartflow/core/money/currency.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_package_codec.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/application/data_management/icons/user_business_icon_models.dart';
import 'package:smartflow/application/shared/transaction_runner.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/id/id_generator.dart';
import 'package:smartflow/domain/insurance/valobj/insurance_enums.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/data_management/backup/drift_backup_gateway.dart';
import 'package:smartflow/infrastructure/data_management/icons/platform_user_business_icon_store.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';

import '../../../helper/test_app_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase database;
  late DriftBackupGateway gateway;
  late PlatformUserBusinessIconStore icons;
  late Directory support;
  late BackupService service;
  var pickedName = 'original.png';

  setUp(() async {
    pickedName = 'original.png';
    database = createTestDatabase();
    support = await Directory.systemTemp.createTemp('backup-restore-');
    icons = PlatformUserBusinessIconStore(
      ids: _Ids(),
      database: database,
      supportDirectory: () async => support,
      pickImage: () async =>
          PickedUserBusinessIcon(name: pickedName, bytes: await _pngBytes()),
    );
    gateway = DriftBackupGateway(database, baseCurrency: Currency.cny);
    service = BackupService(
      baseCurrency: Currency.cny,
      gateway: gateway,
      transactionRunner: DriftTransactionRunner(database),
      assets: icons,
    );
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'cash',
            name: 'Original account',
            accountType: AccountType.asset,
          ),
        );
  });

  tearDown(() async {
    await database.close();
    await support.delete(recursive: true);
  });

  test('rejects undecodable fields before offering a restore plan', () async {
    final original = await service.export();
    final snapshot = BackupPackageCodec.decode(original).snapshot;
    final incoming = _package(
      original,
      snapshot.copyWith(
        tables: {
          ...snapshot.tables,
          BackupTables.accounts: [
            for (final row in snapshot.rows(BackupTables.accounts))
              {...row, if (row['id'] == 'cash') 'name': false},
          ],
        },
      ),
    );

    await expectLater(
      service.prepareRestore(incoming),
      throwsA(isA<BackupValidationException>()),
    );
    expect(
      (await database.select(database.accounts).get())
          .firstWhere((row) => row.id == 'cash')
          .name,
      'Original account',
    );
    expect(await support.list().toList(), isEmpty);
  });

  test(
    'restores the confirmed snapshot over the current persisted state',
    () async {
      final original = await service.export();
      await (database.update(database.accounts)
            ..where((row) => row.id.equals('cash')))
          .write(const AccountsCompanion(balanceMinor: Value(1)));
      final plan = await service.prepareRestore(original);
      expect(plan.diff.isNoop, isFalse);

      await service.restore(plan);

      expect(
        (await database.select(database.accounts).get())
            .firstWhere((row) => row.id == 'cash')
            .balanceMinor,
        0,
      );
    },
  );

  test('replaces only changed tables and retains record references', () async {
    final icon = (await icons.pickAndStore(UserBusinessIconType.account))!;
    await (database.update(database.accounts)
          ..where((row) => row.id.equals('cash')))
        .write(AccountsCompanion(iconKey: Value(icon.refId)));
    await database.batch((batch) {
      batch.insert(
        database.transactions,
        TransactionsCompanion.insert(
          id: 'transaction-1',
          businessPurpose: BusinessPurpose.dailyExpense,
          occurredAt: DateTime.utc(2026, 1, 1),
          postedAt: DateTime.utc(2026, 1, 1),
          primaryAmountMinor: 100,
          baseAmountMinor: 100,
          sourceKind: SourceKind.manual,
        ),
      );
      batch.insert(
        database.transactionBookingRates,
        TransactionBookingRatesCompanion.insert(
          transactionId: 'transaction-1',
          currencyCode: 'CNY',
          rate: '1',
        ),
      );
      batch.insert(
        database.entries,
        EntriesCompanion.insert(
          id: 'entry-1',
          transactionId: 'transaction-1',
          accountId: 'cash',
          direction: EntryDirection.credit,
          amountMinor: 100,
          baseAmountMinor: 100,
        ),
      );
      batch.insert(
        database.appMetadata,
        AppMetadataCompanion.insert(
          key: 'settings.preserved',
          value: 'original',
          updatedAt: Value(DateTime.utc(2026, 1, 1)),
        ),
      );
    });
    final original = await service.export();
    final snapshot = BackupPackageCodec.decode(original).snapshot;
    await (database.update(database.accounts)
          ..where((row) => row.id.equals('cash')))
        .write(const AccountsCompanion(name: Value('Current account')));
    final metadata = await database.select(database.appMetadata).get();
    final plan = await service.prepareRestore(original);

    final written = await _restoreWrites(database, () => service.restore(plan));

    expect(written, {BackupTables.accounts});
    expect((await gateway.readSnapshot()).tables, snapshot.tables);
    expect(await database.select(database.appMetadata).get(), metadata);
    final entry = await database.select(database.entries).getSingle();
    expect(entry.id, 'entry-1');
    expect(entry.transactionId, 'transaction-1');
    expect(entry.accountId, 'cash');
    expect((await icons.load()).single.filePath, icon.filePath);
    expect(await File(icon.filePath).exists(), isTrue);
  });

  test(
    'replaces only preferences and can restore an empty namespace',
    () async {
      await (database.delete(
        database.appMetadata,
      )..where((row) => row.key.like('settings.%'))).go();
      final original = await service.export();
      final snapshot = BackupPackageCodec.decode(original).snapshot;
      expect(snapshot.preferences, isEmpty);
      await database
          .into(database.appMetadata)
          .insert(
            AppMetadataCompanion.insert(
              key: 'settings.extra',
              value: 'current',
            ),
          );
      final internalMetadata = await (database.select(
        database.appMetadata,
      )..where((row) => row.key.like('settings.%').not())).get();
      final plan = await service.prepareRestore(original);

      final written = await _restoreWrites(
        database,
        () => service.restore(plan),
      );

      expect(written, {'app_metadata'});
      final restored = await gateway.readSnapshot();
      expect(restored.tables, snapshot.tables);
      expect(restored.preferences, isEmpty);
      expect(
        await database.select(database.appMetadata).get(),
        internalMetadata,
      );
      expect(await support.list().toList(), isEmpty);
    },
  );

  test('restores only icons without rewriting tables or preferences', () async {
    final icon = (await icons.pickAndStore(UserBusinessIconType.account))!;
    final bytes = await File(icon.filePath).readAsBytes();
    await database
        .into(database.appMetadata)
        .insert(
          AppMetadataCompanion.insert(
            key: 'settings.preserved',
            value: 'original',
            updatedAt: Value(DateTime.utc(2026, 1, 1)),
          ),
        );
    final original = await service.export();
    final snapshot = BackupPackageCodec.decode(original).snapshot;
    await icons.delete(icon);
    final preferences = await (database.select(
      database.appMetadata,
    )..where((row) => row.key.like('settings.%'))).get();
    final plan = await service.prepareRestore(original);

    final written = await _restoreWrites(database, () => service.restore(plan));

    expect(written, {'app_metadata'});
    final restored = await gateway.readSnapshot();
    expect(restored.tables, snapshot.tables);
    expect(restored.preferences, snapshot.preferences);
    expect(
      await (database.select(
        database.appMetadata,
      )..where((row) => row.key.like('settings.%'))).get(),
      preferences,
    );
    final restoredIcon = (await icons.load()).single;
    expect(restoredIcon.refId, icon.refId);
    expect(await File(restoredIcon.filePath).readAsBytes(), bytes);
  });

  test('replaces a changed table containing swapped unique names', () async {
    await database.batch((batch) {
      batch.insertAll(database.books, [
        BooksCompanion.insert(id: 'book-a', name: 'Alpha'),
        BooksCompanion.insert(id: 'book-b', name: 'Beta'),
      ]);
      batch.insert(
        database.transactionBookingRates,
        TransactionBookingRatesCompanion.insert(
          transactionId: 'transaction-1',
          currencyCode: 'CNY',
          rate: '1',
        ),
      );
      batch.insert(
        database.transactions,
        TransactionsCompanion.insert(
          id: 'transaction-1',
          bookId: const Value('book-a'),
          businessPurpose: BusinessPurpose.dailyExpense,
          occurredAt: DateTime.utc(2026, 1, 1),
          postedAt: DateTime.utc(2026, 1, 1),
          primaryAmountMinor: 100,
          baseAmountMinor: 100,
          sourceKind: SourceKind.manual,
        ),
      );
    });
    final original = await service.export();
    final snapshot = BackupPackageCodec.decode(original).snapshot;
    await (database.update(database.books)
          ..where((row) => row.id.equals('book-a')))
        .write(const BooksCompanion(name: Value('Temporary')));
    await (database.update(database.books)
          ..where((row) => row.id.equals('book-b')))
        .write(const BooksCompanion(name: Value('Alpha')));
    await (database.update(database.books)
          ..where((row) => row.id.equals('book-a')))
        .write(const BooksCompanion(name: Value('Beta')));
    final plan = await service.prepareRestore(original);

    final written = await _restoreWrites(database, () => service.restore(plan));

    expect(written, {BackupTables.books});
    expect((await gateway.readSnapshot()).tables, snapshot.tables);
    expect(
      (await database.select(database.transactions).getSingle()).bookId,
      'book-a',
    );
  });

  test(
    'round-trips stored facts without interpreting business rules',
    () async {
      final note = List.filled(101, '记').join();
      await (database.update(
        database.accounts,
      )..where((row) => row.id.equals('cash'))).write(
        const AccountsCompanion(
          balanceMinor: Value(12345),
          parentId: Value('recorded-parent'),
        ),
      );
      await database.batch((batch) {
        batch.insert(
          database.transactionBookingRates,
          TransactionBookingRatesCompanion.insert(
            transactionId: 'recorded-transaction',
            currencyCode: 'CNY',
            rate: '1',
          ),
        );
        batch.insert(
          database.transactions,
          TransactionsCompanion.insert(
            id: 'recorded-transaction',
            bookId: const Value('recorded-book'),
            businessPurpose: BusinessPurpose.dailyExpense,
            occurredAt: DateTime.utc(2026, 1, 1),
            postedAt: DateTime.utc(2026, 1, 1),
            primaryAmountMinor: 100,
            baseAmountMinor: 100,
            sourceKind: SourceKind.manual,
          ),
        );
        batch.insert(
          database.entries,
          EntriesCompanion.insert(
            id: 'recorded-entry',
            transactionId: 'recorded-transaction',
            accountId: 'recorded-account',
            direction: EntryDirection.debit,
            amountMinor: 100,
            baseAmountMinor: 100,
          ),
        );
        batch.insert(
          database.insuredPeople,
          InsuredPeopleCompanion.insert(
            id: 'recorded-person',
            name: '保留成员',
            birthDate: DateTime.utc(1990, 6, 15),
            note: Value(note),
            avatarPreset: const Value(MemberAvatarPreset.male),
          ),
        );
        batch.insert(
          database.appMetadata,
          AppMetadataCompanion.insert(
            key: 'settings.recorded-value',
            value: 'opaque preference content',
          ),
        );
      });
      final snapshot = await gateway.readSnapshot();
      final package = await service.export();
      final target = createTestDatabase();
      addTearDown(target.close);
      final targetGateway = DriftBackupGateway(
        target,
        baseCurrency: Currency.cny,
      );
      final targetService = BackupService(
        baseCurrency: Currency.cny,
        gateway: targetGateway,
        transactionRunner: DriftTransactionRunner(target),
      );

      await targetService.restore(await targetService.prepareRestore(package));

      final restored = await targetGateway.readSnapshot();
      expect(restored.tables, snapshot.tables);
      expect(restored.preferences, snapshot.preferences);
      expect(
        restored
            .rows(BackupTables.accounts)
            .firstWhere((row) => row['id'] == 'cash')['balanceMinor'],
        12345,
      );
      expect(restored.rows(BackupTables.insuredPeople).single['note'], note);
    },
  );

  test('rejects storage constraints before offering a restore plan', () async {
    final original = await service.export();
    final snapshot = BackupPackageCodec.decode(original).snapshot;
    final accounts = snapshot.rows(BackupTables.accounts);
    final books = snapshot.rows(BackupTables.books);
    for (final tables in [
      {
        BackupTables.accounts: [...accounts, accounts.first],
      },
      {
        BackupTables.books: [
          ...books,
          {...books.first, 'id': 'another-book'},
        ],
      },
    ]) {
      final incoming = _package(
        original,
        snapshot.copyWith(tables: {...snapshot.tables, ...tables}),
      );

      await expectLater(
        service.prepareRestore(incoming),
        throwsA(isA<BackupValidationException>()),
      );
      expect((await gateway.readSnapshot()).tables, snapshot.tables);
      expect(await support.list().toList(), isEmpty);
    }
  });

  test('rejects preferences outside the backup data contract', () async {
    final original = await service.export();
    final snapshot = BackupPackageCodec.decode(original).snapshot;
    final metadata = await database.select(database.appMetadata).get();
    for (final preferences in <Map<String, Object?>>[
      {'resources.user_icons.active_root': 'incoming-directory'},
      {'settings.recorded-value': true},
    ]) {
      final incoming = _package(
        original,
        snapshot.copyWith(preferences: preferences),
      );

      await expectLater(
        service.prepareRestore(incoming),
        throwsA(isA<BackupValidationException>()),
      );
      expect(await database.select(database.appMetadata).get(), metadata);
      expect(await support.list().toList(), isEmpty);
    }
  });

  test('requires new confirmation when data changes after preview', () async {
    final original = await service.export();
    await (database.update(database.accounts)
          ..where((row) => row.id.equals('cash')))
        .write(const AccountsCompanion(name: Value('Current account')));
    final plan = await service.prepareRestore(original);
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'new-account',
            name: 'New account',
            accountType: AccountType.asset,
          ),
        );

    await expectLater(
      service.restore(plan),
      throwsA(
        isA<BusinessException>().having(
          (error) => error.code,
          'code',
          'backup.current_changed',
        ),
      ),
    );

    final rows = await database.select(database.accounts).get();
    expect(rows.firstWhere((row) => row.id == 'cash').name, 'Current account');
    expect(rows.any((row) => row.id == 'new-account'), isTrue);
    expect(await support.list().toList(), isEmpty);
  });

  test('also detects user icon changes made after preview', () async {
    final original = await service.export();
    final plan = await service.prepareRestore(original);
    final uploaded = await icons.pickAndStore(UserBusinessIconType.account);

    await expectLater(
      service.restore(plan),
      throwsA(
        isA<BusinessException>().having(
          (error) => error.code,
          'code',
          'backup.current_changed',
        ),
      ),
    );

    expect((await icons.load()).single.refId, uploaded!.refId);
    expect(await File(uploaded.filePath).exists(), isTrue);
  });

  test(
    'icon activation failure rolls back both stores and preserves queued writes',
    () async {
      pickedName = 'original.png';
      final originalIcon = (await icons.pickAndStore(
        UserBusinessIconType.account,
      ))!;
      await (database.update(database.accounts)
            ..where((row) => row.id.equals('cash')))
          .write(AccountsCompanion(iconKey: Value(originalIcon.refId)));
      final original = await service.export();
      final snapshot = BackupPackageCodec.decode(original).snapshot;
      final png = await File(originalIcon.filePath).readAsBytes();
      final incoming = _package(
        original,
        snapshot.copyWith(
          tables: {
            ...snapshot.tables,
            BackupTables.accounts: [
              for (final row in snapshot.rows(BackupTables.accounts))
                {
                  ...row,
                  if (row['id'] == 'cash') ...{
                    'name': 'Incoming account',
                    'iconKey': 'user:account:my-icons:incoming-icon',
                  },
                },
            ],
          },
        ),
        assets: _iconFiles(png),
      );
      final controlled = _ControlledAssets(icons);
      addTearDown(() {
        if (!controlled.release.isCompleted) controlled.release.complete();
      });
      final restoringService = BackupService(
        baseCurrency: Currency.cny,
        gateway: gateway,
        transactionRunner: DriftTransactionRunner(database),
        assets: controlled,
      );
      final plan = await restoringService.prepareRestore(incoming);
      final restoring = expectLater(
        restoringService.restore(plan),
        throwsA(same(controlled.failure)),
      );
      await controlled.entered.future.timeout(const Duration(seconds: 15));
      var writeFinished = false;
      final writing = database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'queued-account',
              name: 'Queued account',
              accountType: AccountType.asset,
            ),
          )
          .then((_) => writeFinished = true);
      pickedName = 'queued.png';
      final uploading = icons.pickAndStore(UserBusinessIconType.category);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(writeFinished, isFalse);
      controlled.release.complete();
      await restoring;
      await writing;
      final queuedIcon = (await uploading)!;

      final rows = await database.select(database.accounts).get();
      final cash = rows.firstWhere((row) => row.id == 'cash');
      expect(cash.name, 'Original account');
      expect(cash.iconKey, originalIcon.refId);
      expect(rows.any((row) => row.id == 'queued-account'), isTrue);
      expect(
        (await icons.load()).map((record) => record.refId),
        unorderedEquals([originalIcon.refId, queuedIcon.refId]),
      );
      expect(await File(originalIcon.filePath).exists(), isTrue);
      expect(
        await File(
          '${support.path}/user_icons/icons/account/incoming-icon.png',
        ).exists(),
        isFalse,
      );
      expect(
        (await support.list().toList()).map(
          (entry) => entry.path.split(Platform.pathSeparator).last,
        ),
        ['user_icons'],
      );
    },
  );

  for (final withIcons in [false, true]) {
    test(
      withIcons
          ? 'transaction failure after icon activation restores the previous directory'
          : 'transaction failure after table writes restores current data',
      () async {
        final original = await service.export();
        final snapshot = BackupPackageCodec.decode(original).snapshot;
        final incoming = _package(
          original,
          snapshot.copyWith(
            tables: {
              ...snapshot.tables,
              BackupTables.accounts: [
                for (final row in snapshot.rows(BackupTables.accounts))
                  {...row, if (row['id'] == 'cash') 'name': 'Incoming account'},
              ],
            },
          ),
          assets: withIcons ? _iconFiles(await _pngBytes()) : const {},
        );
        final runner = _FailingCommitRunner(database);
        final restoringService = BackupService(
          baseCurrency: Currency.cny,
          gateway: gateway,
          transactionRunner: runner,
          assets: icons,
        );
        final plan = await restoringService.prepareRestore(incoming);
        runner.fail = true;

        await expectLater(
          restoringService.restore(plan),
          throwsA(same(runner.failure)),
        );

        expect(
          (await database.select(database.accounts).get())
              .firstWhere((row) => row.id == 'cash')
              .name,
          'Original account',
        );
        expect(await icons.load(), isEmpty);
        expect(await support.list().toList(), isEmpty);
      },
    );
  }

  test(
    'closing a canceled plan removes staging and leaves live data untouched',
    () async {
      final original = await service.export();
      final snapshot = BackupPackageCodec.decode(original).snapshot;
      final plan = await service.prepareRestore(
        _package(original, snapshot, assets: _iconFiles(await _pngBytes())),
      );

      await plan.close();
      await plan.close();

      expect(
        BackupDiff.compare(snapshot, await gateway.readSnapshot()).isNoop,
        isTrue,
      );
      expect(await icons.load(), isEmpty);
      expect(await support.list().toList(), isEmpty);
      await expectLater(service.restore(plan), throwsA(isA<StateError>()));
    },
  );

  test(
    'equal data does not publish database writes and a plan is single-use',
    () async {
      final updates = <Set<TableUpdate>>[];
      final subscription = database
          .tableUpdates(TableUpdateQuery.onTable(database.accounts))
          .listen(updates.add);
      addTearDown(subscription.cancel);
      final plan = await service.prepareRestore(await service.export());
      expect(plan.diff.isNoop, isTrue);

      expect((await service.restore(plan)).isNoop, isTrue);
      await Future<void>.delayed(Duration.zero);
      expect(updates, isEmpty);
      await expectLater(service.restore(plan), throwsA(isA<StateError>()));
    },
  );

  test(
    'keeps every book identity and timestamp through complete replacement',
    () async {
      await database
          .into(database.books)
          .insert(
            BooksCompanion.insert(
              id: 'travel-book',
              name: 'Travel',
              createdAt: Value(DateTime.utc(2026, 1, 1)),
              updatedAt: Value(DateTime.utc(2026, 2, 1)),
            ),
          );
      final original = await service.export();
      await (database.delete(
        database.books,
      )..where((row) => row.id.equals('travel-book'))).go();

      await service.restore(await service.prepareRestore(original));

      final restored = (await database.select(database.books).get()).firstWhere(
        (row) => row.id == 'travel-book',
      );
      expect(restored.name, 'Travel');
      expect(restored.createdAt.toUtc(), DateTime.utc(2026, 1, 1));
      expect(restored.updatedAt.toUtc(), DateTime.utc(2026, 2, 1));
    },
  );
}

Future<Set<String>> _restoreWrites(
  AppDatabase database,
  Future<BackupDiff> Function() restore,
) async {
  final written = <String>{};
  final subscription = database
      .tableUpdates(TableUpdateQuery.onAllTables(database.allTables))
      .listen(
        (updates) => written.addAll(updates.map((update) => update.table)),
      );
  try {
    await restore();
    await Future<void>.delayed(Duration.zero);
    return Set.unmodifiable(written);
  } finally {
    await subscription.cancel();
  }
}

BackupPackage _package(
  BackupPackage template,
  BackupSnapshot snapshot, {
  Map<String, Uint8List>? assets,
}) => BackupPackageCodec.encode(
  snapshot,
  assets: assets ?? BackupPackageCodec.decode(template).assets,
  appVersion: template.manifest.appVersion,
  schemaVersion: template.manifest.schemaVersion,
  baseCurrency: template.manifest.baseCurrency,
  minorUnit: template.manifest.minorUnit,
  createdAt: template.manifest.createdAt,
  backupId: template.manifest.backupId,
);

Map<String, Uint8List> _iconFiles(Uint8List png) => {
  'business_icons/manifest.json': Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schemaVersion': 1,
        'icons': [
          {
            'type': 'account',
            'key': 'incoming-icon',
            'label': 'Incoming icon',
            'createdAt': '2026-01-01T00:00:00Z',
          },
        ],
      }),
    ),
  ),
  'business_icons/icons/account/incoming-icon.png': png,
};

class _Ids implements IdGenerator {
  var next = 0;
  @override
  String newId() => 'test-icon-${++next}';
}

class _ControlledAssets implements BackupAssetStore {
  _ControlledAssets(this.inner);
  final BackupAssetStore inner;
  final entered = Completer<void>();
  final release = Completer<void>();
  final failure = Exception('Injected icon activation failure');
  @override
  Future<T> runExclusive<T>(Future<T> Function() action) =>
      inner.runExclusive(action);
  @override
  Future<Map<String, Uint8List>> exportBackupFiles() =>
      inner.exportBackupFiles();
  @override
  Future<BackupAssetReplacement> prepareBackupFiles(
    Map<String, Uint8List> files,
  ) async =>
      _ControlledReplacement(await inner.prepareBackupFiles(files), this);
}

class _ControlledReplacement implements BackupAssetReplacement {
  const _ControlledReplacement(this.inner, this.control);
  final BackupAssetReplacement inner;
  final _ControlledAssets control;
  @override
  Future<void> activate() async {
    await inner.activate();
    control.entered.complete();
    await control.release.future;
    throw control.failure;
  }

  @override
  Future<void> rollback() => inner.rollback();
  @override
  Future<void> close() => inner.close();
}

class _FailingCommitRunner implements TransactionRunner {
  _FailingCommitRunner(this.database);
  final AppDatabase database;
  final failure = Exception('Injected transaction commit failure');
  bool fail = false;
  @override
  Future<T> run<T>(Future<T> Function() body) => database.transaction(() async {
    final result = await body();
    if (fail) throw failure;
    return result;
  });
}

Future<Uint8List> _pngBytes() async {
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawColor(const ui.Color(0xff3366ff), ui.BlendMode.src);
  final picture = recorder.endRecording();
  final image = await picture.toImage(2, 2);
  picture.dispose();
  final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
  image.dispose();
  return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
}
