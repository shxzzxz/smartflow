import 'package:smartflow/core/money/currency.dart';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:smartflow/application/data_management/backup/automatic_backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_service.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/infrastructure/data_management/backup/backup_zip_codec.dart';
import 'package:smartflow/infrastructure/data_management/backup/platform_automatic_backup_storage.dart';

import '../../../helper/backup_snapshot.dart';
import '../../../helper/backup_workflow.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late BackupPackage package;
  setUp(() async {
    package = await BackupService(
      baseCurrency: Currency.cny,
      gateway: MemoryBackupGateway(createBackupSnapshot()),
      transactionRunner: const DirectTransactionRunner(),
    ).export(createdAt: DateTime.utc(2026, 1, 1));
  });

  group('filesystem', () {
    late Directory root;
    late AutomaticBackupDirectory directory;
    late PlatformAutomaticBackupStorage storage;
    setUp(() async {
      root = await Directory.systemTemp.createTemp(
        'smartflow-auto-storage-test-',
      );
      directory = AutomaticBackupDirectory(location: root.path, label: 'test');
      storage = PlatformAutomaticBackupStorage(
        android: false,
        directoryPicker: () async => root.path,
      );
    });
    tearDown(() => root.delete(recursive: true));

    test(
      'published files are portable ZIP packages with no staging file',
      () async {
        final entry = await storage.save(directory, package);
        final files = await Directory(
          p.join(root.path, PlatformAutomaticBackupStorage.folderName),
        ).list().toList();
        expect(files, hasLength(1));
        expect(p.basename(files.single.path), entry.filename);
        final read = await storage.read(directory, entry);
        expect(read.manifest.backupId, package.manifest.backupId);
        expect(read.files.keys.toSet(), package.files.keys.toSet());
        final direct = const BackupZipCodec().decode(
          await File(files.single.path).readAsBytes(),
        );
        expect(direct.manifest.backupId, package.manifest.backupId);
      },
    );

    test(
      'unfinished and manually named files never enter automatic history',
      () async {
        final entry = await storage.save(directory, package);
        final managed = p.join(
          root.path,
          PlatformAutomaticBackupStorage.folderName,
        );
        final pending = File(p.join(managed, '${entry.filename}.pending'));
        final manual = File(p.join(managed, 'smartflow-backup-manual.zip'));
        await pending.writeAsString('interrupted');
        await manual.writeAsBytes(const BackupZipCodec().encode(package));
        expect((await storage.list(directory)).single.filename, entry.filename);
        await storage.delete(directory, entry);
        expect(await storage.list(directory), isEmpty);
        expect(await pending.exists(), isTrue);
        expect(await manual.exists(), isTrue);
      },
    );

    test(
      'an entry outside the managed namespace cannot be read or deleted',
      () async {
        final manual = File(p.join(root.path, 'manual.zip'));
        await manual.writeAsString('keep');
        final entry = AutomaticBackupEntry(
          filename: '../manual.zip',
          createdAt: DateTime.utc(2026),
          byteCount: 4,
        );
        await expectLater(
          storage.read(directory, entry),
          throwsA(isA<BackupValidationException>()),
        );
        await expectLater(
          storage.delete(directory, entry),
          throwsA(isA<BackupValidationException>()),
        );
        expect(await manual.readAsString(), 'keep');
      },
    );

    test(
      'a file occupying the managed folder is preserved and rejected',
      () async {
        final blocker = File(
          p.join(root.path, PlatformAutomaticBackupStorage.folderName),
        );
        await blocker.writeAsString('keep');
        await expectLater(
          storage.save(directory, package),
          throwsA(isA<InfrastructureException>()),
        );
        expect(await blocker.readAsString(), 'keep');
      },
    );

    test('ZIP capacity failure leaves existing files unchanged', () async {
      final original = await storage.save(directory, package);
      final limited = PlatformAutomaticBackupStorage(
        android: false,
        codec: const BackupZipCodec(maxBytes: 32),
      );
      await expectLater(
        limited.save(directory, package),
        throwsA(isA<BackupValidationException>()),
      );
      expect(
        (await storage.list(directory)).single.filename,
        original.filename,
      );
    });

    test(
      'invalid absolute-path configuration does not fall back to app storage',
      () async {
        await expectLater(
          storage.save(
            const AutomaticBackupDirectory(
              location: 'relative',
              label: 'relative',
            ),
            package,
          ),
          throwsA(isA<InfrastructureException>()),
        );
        expect(await root.list().toList(), isEmpty);
      },
    );
  });

  group('Android channel', () {
    const channel = MethodChannel('test.automatic_backup');
    const directory = AutomaticBackupDirectory(
      location: 'content://documents/tree/primary%3ABackups',
      label: 'Backups',
    );
    late PlatformAutomaticBackupStorage storage;
    setUp(() {
      storage = PlatformAutomaticBackupStorage(android: true, channel: channel);
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test(
      'the selected tree URI is used for ZIP save, read, and delete',
      () async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              calls.add(call);
              switch (call.method) {
                case 'pickDirectory':
                  return {
                    'location': directory.location,
                    'label': directory.label,
                  };
                case 'read':
                  return const BackupZipCodec().encode(package);
                default:
                  return null;
              }
            });
        expect((await storage.pickDirectory())?.location, directory.location);
        final entry = await storage.save(directory, package);
        final read = await storage.read(directory, entry);
        await storage.delete(directory, entry);
        expect(read.manifest.backupId, package.manifest.backupId);
        for (final call in calls.skip(1)) {
          expect((call.arguments as Map)['directory'], directory.location);
          expect((call.arguments as Map)['filename'], entry.filename);
        }
        final bytes = (calls[1].arguments as Map)['bytes'] as Uint8List;
        expect(
          const BackupZipCodec().decode(bytes).manifest.backupId,
          package.manifest.backupId,
        );
      },
    );

    test('history filters manual exports and unfinished documents', () async {
      final stamp = package.manifest.createdAt.microsecondsSinceEpoch;
      final id = package.manifest.backupId;
      final filename = 'smartflow-auto-$stamp-$id.zip';
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            channel,
            (call) async => [
              {'filename': filename, 'byteCount': 100},
              {'filename': '$filename.pending', 'byteCount': 25},
              {'filename': 'smartflow-backup-manual.zip', 'byteCount': 100},
            ],
          );
      expect((await storage.list(directory)).single.filename, filename);
    });

    test('expired permissions surface a recoverable directory error', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            throw PlatformException(code: 'directory_unavailable');
          });
      await expectLater(
        storage.list(directory),
        throwsA(
          isA<InfrastructureException>().having(
            (error) => error.code,
            'code',
            AutomaticBackupErrorCode.directoryUnavailable.code,
          ),
        ),
      );
    });
  });
}
