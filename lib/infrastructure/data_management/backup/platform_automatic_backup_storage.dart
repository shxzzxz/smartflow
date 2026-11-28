import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../../application/data_management/backup/automatic_backup_models.dart';
import '../../../application/data_management/backup/backup_models.dart';
import '../../../application/data_management/backup/port/automatic_backup_storage.dart';
import '../../../core/error/app_exception.dart';
import 'backup_zip_codec.dart';

/// Publishes completed ZIPs in a separate folder; manual exports are never listed.
class PlatformAutomaticBackupStorage implements AutomaticBackupStorage {
  PlatformAutomaticBackupStorage({
    BackupZipCodec codec = const BackupZipCodec(),
    MethodChannel channel = const MethodChannel(
      'com.shxzz.smartflow/automatic_backup',
    ),
    bool? android,
    Future<String?> Function()? directoryPicker,
  }) : _codec = codec,
       _channel = channel,
       _android = android ?? Platform.isAndroid,
       _directoryPicker = directoryPicker ?? _pickDesktopDirectory;

  static const folderName = 'SmartFlow-AutoBackups';
  static final _filenamePattern = RegExp(
    r'^smartflow-auto-(\d{1,20})-[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\.zip$',
  );
  final BackupZipCodec _codec;
  final MethodChannel _channel;
  final bool _android;
  final Future<String?> Function() _directoryPicker;

  static Future<String?> _pickDesktopDirectory() =>
      FilePicker.getDirectoryPath(dialogTitle: '选择自动备份目录');

  @override
  Future<AutomaticBackupDirectory?> pickDirectory() =>
      _guard(AutomaticBackupErrorCode.pickFailed, () async {
        if (_android) {
          final result = await _channel.invokeMapMethod<String, dynamic>(
            'pickDirectory',
          );
          if (result == null) return null;
          return AutomaticBackupDirectory(
            location: result['location'] as String,
            label: result['label'] as String,
          );
        }
        final path = await _directoryPicker();
        if (path == null) return null;
        return AutomaticBackupDirectory(location: path, label: path);
      });

  @override
  Future<AutomaticBackupEntry> save(
    AutomaticBackupDirectory directory,
    BackupPackage package,
  ) => _guard(AutomaticBackupErrorCode.writeFailed, () async {
    final bytes = _codec.encode(package);
    final timestamp = package.manifest.createdAt.toUtc().microsecondsSinceEpoch;
    final id = package.manifest.backupId;
    final filename = 'smartflow-auto-$timestamp-$id.zip';
    final entry = _entry(filename, bytes.length);
    if (entry == null) {
      throw const BackupValidationException('自动备份文件标识无效。');
    }
    if (_android) {
      await _channel.invokeMethod<void>('save', {
        'directory': directory.location,
        'filename': filename,
        'bytes': bytes,
      });
      return entry;
    }
    final root = await _directory(directory, create: true);
    final file = File(p.join(root.path, filename));
    final pending = File('${file.path}.pending');
    try {
      if (await file.exists()) {
        throw const FileSystemException('Backup file already exists.');
      }
      await pending.writeAsBytes(bytes, flush: true);
      final storedHash = await sha256.bind(pending.openRead()).first;
      if (storedHash != sha256.convert(bytes)) {
        throw const FileSystemException('Backup write verification failed.');
      }
      await pending.rename(file.path);
      return entry;
    } finally {
      try {
        if (await pending.exists()) await pending.delete();
      } on FileSystemException {
        // A failed staging cleanup must not hide the original write outcome.
      }
    }
  });

  @override
  Future<List<AutomaticBackupEntry>> list(AutomaticBackupDirectory directory) =>
      _guard(AutomaticBackupErrorCode.directoryUnavailable, () async {
        final entries = <AutomaticBackupEntry>[];
        if (_android) {
          final rows = await _channel.invokeListMethod<dynamic>('list', {
            'directory': directory.location,
          });
          for (final row in rows ?? const []) {
            final values = row as Map;
            final entry = _entry(
              values['filename'] as String,
              (values['byteCount'] as num?)?.toInt() ?? 0,
            );
            if (entry != null) entries.add(entry);
          }
        } else {
          final root = await _directory(directory);
          if (await root.exists()) {
            await for (final entity in root.list(followLinks: false)) {
              if (entity is! File) continue;
              final entry = _entry(
                p.basename(entity.path),
                await entity.length(),
              );
              if (entry != null) entries.add(entry);
            }
          }
        }
        entries.sort((a, b) {
          final time = b.createdAt.compareTo(a.createdAt);
          return time != 0 ? time : b.filename.compareTo(a.filename);
        });
        return entries;
      });

  @override
  Future<BackupPackage> read(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  ) => _guard(AutomaticBackupErrorCode.readFailed, () async {
    _requireOwned(entry);
    final Uint8List bytes;
    if (_android) {
      bytes = (await _channel.invokeMethod<Uint8List>('read', {
        'directory': directory.location,
        'filename': entry.filename,
        'maxBytes': _codec.maxBytes,
      }))!;
    } else {
      final file = await _file(directory, entry);
      if (await file.length() > _codec.maxBytes) {
        throw const BackupValidationException('备份 ZIP 文件大小超过限制。');
      }
      bytes = await file.readAsBytes();
    }
    return _codec.decode(bytes);
  });

  @override
  Future<void> delete(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry,
  ) => _guard(AutomaticBackupErrorCode.cleanupFailed, () async {
    _requireOwned(entry);
    if (_android) {
      await _channel.invokeMethod<void>('delete', {
        'directory': directory.location,
        'filename': entry.filename,
      });
    } else {
      final file = await _file(directory, entry, allowMissing: true);
      if (await file.exists()) await file.delete();
    }
  });

  Future<Directory> _directory(
    AutomaticBackupDirectory selected, {
    bool create = false,
  }) async {
    if (!p.isAbsolute(selected.location)) {
      throw InfrastructureException(
        AutomaticBackupErrorCode.directoryUnavailable,
      );
    }
    final parent = await Directory(selected.location).resolveSymbolicLinks();
    final path = p.join(parent, folderName);
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type != FileSystemEntityType.notFound &&
        type != FileSystemEntityType.directory) {
      throw InfrastructureException(
        AutomaticBackupErrorCode.directoryUnavailable,
      );
    }
    final root = Directory(path);
    if (create) await root.create();
    if (await root.exists()) {
      final resolved = await root.resolveSymbolicLinks();
      if (!p.equals(p.dirname(resolved), parent)) {
        throw InfrastructureException(
          AutomaticBackupErrorCode.directoryUnavailable,
        );
      }
    }
    return root;
  }

  Future<File> _file(
    AutomaticBackupDirectory directory,
    AutomaticBackupEntry entry, {
    bool allowMissing = false,
  }) async {
    final root = await _directory(directory);
    final path = p.join(root.path, entry.filename);
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type != FileSystemEntityType.file &&
        !(allowMissing && type == FileSystemEntityType.notFound)) {
      throw const FileSystemException('Backup file is unavailable.');
    }
    return File(path);
  }

  void _requireOwned(AutomaticBackupEntry entry) {
    if (_entry(entry.filename, entry.byteCount) == null) {
      throw const BackupValidationException('文件不属于自动备份通道。');
    }
  }

  AutomaticBackupEntry? _entry(String filename, int byteCount) {
    final match = _filenamePattern.firstMatch(filename);
    if (match == null) return null;
    final timestamp = int.tryParse(match.group(1)!);
    if (timestamp == null) return null;
    try {
      return AutomaticBackupEntry(
        filename: filename,
        createdAt: DateTime.fromMicrosecondsSinceEpoch(timestamp, isUtc: true),
        byteCount: byteCount,
      );
    } on ArgumentError {
      return null;
    }
  }

  Future<T> _guard<T>(
    AutomaticBackupErrorCode code,
    Future<T> Function() action,
  ) async {
    try {
      return await action();
    } on AppException {
      rethrow;
    } on BackupValidationException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        error is PlatformException && error.code == 'directory_unavailable'
            ? AutomaticBackupErrorCode.directoryUnavailable
            : code,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}
