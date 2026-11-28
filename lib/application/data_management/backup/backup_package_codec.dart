import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

import 'backup_models.dart';
import 'backup_migration.dart';
import 'backup_wire_codes.dart';

class BackupContent {
  const BackupContent({
    required this.manifest,
    required this.snapshot,
    required this.assets,
  });
  final BackupManifest manifest;
  final BackupSnapshot snapshot;
  final Map<String, Uint8List> assets;
}

/// Encodes the current package and checks/upgrades an incoming logical package.
abstract final class BackupPackageCodec {
  static const _maxRowsPerFile = 10000;

  static BackupPackage encode(
    BackupSnapshot snapshot, {
    required Map<String, Uint8List> assets,
    required String appVersion,
    required int schemaVersion,
    required String baseCurrency,
    required int minorUnit,
    required DateTime createdAt,
    required String backupId,
  }) {
    final descriptors = <BackupFileDescriptor>[];
    final files = <String, Uint8List>{};
    for (final table in BackupTables.all) {
      final rows = snapshot.rows(table);
      final chunks = <List<BackupJson>>[];
      for (var start = 0; start < rows.length; start += _maxRowsPerFile) {
        final end = start + _maxRowsPerFile < rows.length
            ? start + _maxRowsPerFile
            : rows.length;
        chunks.add(rows.sublist(start, end));
      }
      if (chunks.isEmpty) chunks.add(const []);
      for (var index = 0; index < chunks.length; index++) {
        final suffix = chunks.length == 1
            ? '$table.ndjson'
            : '$table-${(index + 1).toString().padLeft(4, '0')}.ndjson';
        final relativePath = '${BackupTables.sectionFor(table)}/$suffix';
        final bytes = _encodeNdjson(chunks[index]);
        files[relativePath] = bytes;
        descriptors.add(
          BackupFileDescriptor(
            path: relativePath,
            table: table,
            rowCount: chunks[index].length,
            byteCount: bytes.length,
            sha256: sha256.convert(bytes).toString(),
          ),
        );
      }
    }
    final preferencesBytes = Uint8List.fromList(
      utf8.encode(
        const JsonEncoder.withIndent('  ').convert(snapshot.preferences),
      ),
    );
    files['preferences.json'] = preferencesBytes;
    descriptors.add(
      BackupFileDescriptor(
        path: 'preferences.json',
        table: BackupTables.preferences,
        rowCount: snapshot.preferences.length,
        byteCount: preferencesBytes.length,
        sha256: sha256.convert(preferencesBytes).toString(),
      ),
    );
    final assetDescriptors = <BackupAssetDescriptor>[];
    for (final entry in assets.entries) {
      if (files.containsKey(entry.key)) {
        throw BackupValidationException('备份文件路径重复: ${entry.key}');
      }
      final bytes = Uint8List.fromList(entry.value);
      files[entry.key] = bytes;
      assetDescriptors.add(
        BackupAssetDescriptor(
          path: entry.key,
          byteCount: bytes.length,
          sha256: sha256.convert(bytes).toString(),
        ),
      );
    }

    final manifest = BackupManifest(
      formatVersion: BackupManifest.currentFormatVersion,
      backupSchemaVersion: BackupManifest.currentBackupSchemaVersion,
      appVersion: appVersion,
      schemaVersion: schemaVersion,
      createdAt: createdAt.toUtc(),
      baseCurrency: baseCurrency.toUpperCase(),
      minorUnit: minorUnit,
      backupId: backupId,
      files: List.unmodifiable(descriptors),
      assetFiles: List.unmodifiable(assetDescriptors),
    );
    return BackupPackage(manifest: manifest, files: files);
  }

  static BackupContent decode(BackupPackage package) {
    final manifest = BackupManifest.fromJson(package.manifest.toJson());
    if (manifest.backupSchemaVersion <
            BackupManifest.minimumSupportedBackupSchemaVersion ||
        manifest.backupSchemaVersion >
            BackupManifest.currentBackupSchemaVersion) {
      throw BackupValidationException(
        '备份 backupSchemaVersion ${manifest.backupSchemaVersion} 不受支持；'
        '当前支持范围是 '
        '${BackupManifest.minimumSupportedBackupSchemaVersion}'
        '..${BackupManifest.currentBackupSchemaVersion}。',
      );
    }
    final tables = <String, Iterable<BackupJson>>{};
    var hasPreferences = false;
    for (final descriptor in manifest.files) {
      final bytes = package.files[descriptor.path];
      if (bytes == null) {
        throw BackupValidationException('备份缺少文件: ${descriptor.path}');
      }
      if (bytes.length != descriptor.byteCount) {
        throw BackupValidationException('文件大小校验失败: ${descriptor.path}');
      }
      if (sha256.convert(bytes).toString().toLowerCase() != descriptor.sha256) {
        throw BackupValidationException('文件完整性校验失败: ${descriptor.path}');
      }
      if (descriptor.table == BackupTables.preferences) {
        if (hasPreferences) {
          throw const BackupValidationException('备份重复包含 preferences.json。');
        }
        final decoded = jsonDecode(utf8.decode(bytes));
        if (decoded is! Map) {
          throw const BackupValidationException('preferences.json 必须是对象。');
        }
        if (decoded.length != descriptor.rowCount) {
          throw BackupValidationException('preferences.json 行数校验失败。');
        }
        if (decoded.keys.any((key) => key is! String)) {
          throw const BackupValidationException('preferences.json 键必须是字符串。');
        }
        if (decoded.entries.any(
          (entry) =>
              !(entry.key as String).startsWith('settings.') ||
              entry.value is! String,
        )) {
          throw const BackupValidationException('用户偏好必须是 settings.* 下的字符串值。');
        }
        tables[BackupTables.preferences] = [
          {
            for (final entry in decoded.entries)
              entry.key as String: entry.value,
          },
        ];
        hasPreferences = true;
        continue;
      }
      final rows = _decodeNdjson(bytes, descriptor.path);
      if (rows.length != descriptor.rowCount) {
        throw BackupValidationException('文件行数校验失败: ${descriptor.path}');
      }
      final existing = tables[descriptor.table];
      tables[descriptor.table] = existing == null
          ? rows
          : [...existing, ...rows];
    }
    if (!hasPreferences) {
      throw const BackupValidationException('备份缺少 preferences.json。');
    }
    final assets = <String, Uint8List>{};
    for (final descriptor in manifest.assetFiles) {
      final bytes = package.files[descriptor.path];
      if (bytes == null) {
        throw BackupValidationException('备份缺少资源文件: ${descriptor.path}');
      }
      if (bytes.length != descriptor.byteCount) {
        throw BackupValidationException('资源文件大小校验失败: ${descriptor.path}');
      }
      if (sha256.convert(bytes).toString().toLowerCase() != descriptor.sha256) {
        throw BackupValidationException('资源文件完整性校验失败: ${descriptor.path}');
      }
      assets[descriptor.path] = bytes;
    }
    for (final table in BackupMigration.requiredTablesFor(
      manifest.backupSchemaVersion,
    )) {
      if (!tables.containsKey(table)) {
        throw BackupValidationException('备份缺少业务表文件: $table');
      }
    }
    final preferences = (tables.remove(BackupTables.preferences)!.single);
    final decoded = BackupSnapshot(tables: tables, preferences: preferences);
    final snapshot = BackupMigration.upgrade(
      decoded,
      fromVersion: manifest.backupSchemaVersion,
    );
    BackupWireCodes.validate(snapshot);
    return BackupContent(
      manifest: manifest,
      snapshot: snapshot,
      assets: Map.unmodifiable(assets),
    );
  }

  static Uint8List _encodeNdjson(Iterable<BackupJson> rows) {
    final buffer = StringBuffer();
    for (final row in rows) {
      buffer.writeln(jsonEncode(row));
    }
    return Uint8List.fromList(utf8.encode(buffer.toString()));
  }

  static List<BackupJson> _decodeNdjson(Uint8List bytes, String path) {
    final text = utf8.decode(bytes, allowMalformed: false);
    if (text.isEmpty) return const [];
    final rows = <BackupJson>[];
    for (final line in const LineSplitter().convert(text)) {
      if (line.trim().isEmpty) continue;
      final decoded = jsonDecode(line);
      if (decoded is! Map) {
        throw BackupValidationException('$path 包含非 JSON 对象记录。');
      }
      if (decoded.keys.any((key) => key is! String)) {
        throw BackupValidationException('$path 包含非字符串 JSON 键。');
      }
      rows.add({
        for (final entry in decoded.entries) entry.key as String: entry.value,
      });
    }
    return rows;
  }
}
