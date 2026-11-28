import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_package_codec.dart';
import 'package:smartflow/infrastructure/data_management/backup/backup_zip_codec.dart';

import '../../../helper/backup_snapshot.dart';

void main() {
  const codec = BackupZipCodec();

  test('round-trips all package files, including more than 256 entries', () {
    final package = _package({
      for (var index = 0; index < 270; index++)
        'business_icons/icons/account/icon-$index.png': Uint8List.fromList([
          index % 256,
        ]),
    });

    final decoded = codec.decode(codec.encode(package));

    expect(decoded.files, package.files);
    expect(decoded.manifest.toJson(), package.manifest.toJson());
    expect(
      BackupPackageCodec.decode(decoded).snapshot.tables.keys,
      containsAll(BackupTables.all),
    );
  });

  test('applies the same entry limit on export and import', () {
    final package = _package({});
    const limited = BackupZipCodec(maxEntries: 10);

    expect(
      () => limited.encode(package),
      throwsA(isA<BackupValidationException>()),
    );
    expect(
      () => limited.decode(codec.encode(package)),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test(
    'checks inflated size on both sides even when compressed bytes are small',
    () {
      final package = _package({'business_icons/large.png': Uint8List(20000)});
      final bytes = codec.encode(package);
      const limited = BackupZipCodec(maxBytes: 12000);
      expect(bytes.length, lessThan(limited.maxBytes));

      expect(
        () => limited.encode(package),
        throwsA(isA<BackupValidationException>()),
      );
      expect(
        () => limited.decode(bytes),
        throwsA(isA<BackupValidationException>()),
      );
    },
  );

  test('uses the same per-file limit on export and import', () {
    final package = _package({'business_icons/large.png': Uint8List(20000)});
    const limited = BackupZipCodec(maxFileBytes: 15000);

    expect(
      () => limited.encode(package),
      throwsA(isA<BackupValidationException>()),
    );
    expect(
      () => limited.decode(codec.encode(package)),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test('rejects an unsafe path in either direction', () {
    final package = _package({'../escape.png': Uint8List(0)});
    expect(
      () => codec.encode(package),
      throwsA(isA<BackupValidationException>()),
    );
    final archive = Archive()
      ..add(ArchiveFile.bytes('../escape.png', Uint8List(0)));

    expect(
      () => codec.decode(ZipEncoder().encodeBytes(archive)),
      throwsA(isA<BackupValidationException>()),
    );
  });

  test('rejects duplicate ZIP headers before decoding package contents', () {
    final archive = Archive()
      ..add(ArchiveFile.bytes('a.txt', Uint8List(0)))
      ..add(ArchiveFile.bytes('b.txt', Uint8List(0)));
    final bytes = ZipEncoder().encodeBytes(archive);
    final marker = utf8.encode('b.txt');
    for (var index = 0; index <= bytes.length - marker.length; index++) {
      if (List.generate(
        marker.length,
        (offset) => bytes[index + offset] == marker[offset],
      ).every((same) => same)) {
        bytes[index] = 'a'.codeUnitAt(0);
      }
    }

    expect(
      () => codec.decode(bytes),
      throwsA(isA<BackupValidationException>()),
    );
  });
}

BackupPackage _package(Map<String, Uint8List> assets) =>
    BackupPackageCodec.encode(
      createBackupSnapshot(),
      assets: assets,
      appVersion: 'test',
      schemaVersion: 70,
      baseCurrency: 'CNY',
      minorUnit: 2,
      createdAt: DateTime.utc(2026, 1, 1),
      backupId: 'test-backup',
    );
