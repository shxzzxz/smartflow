import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:logging/logging.dart';

import '../../../application/data_management/backup/backup_archive.dart';
import '../../../application/data_management/backup/backup_models.dart';
import '../../../core/error/app_error_code.dart';
import '../../../core/error/app_exception.dart';
import 'backup_zip_codec.dart';

final _logger = Logger('infra.backup');

enum _BackupArchiveErrorCode implements AppErrorCode {
  compressFailed(
    code: 'infra.backup.compress_failed',
    defaultMessage: '无法生成备份压缩包，请稍后重试。',
  ),
  pickerFailed(
    code: 'infra.backup.picker_failed',
    defaultMessage: '无法打开文件选择器，请稍后重试。',
  ),
  readFailed(
    code: 'infra.backup.read_failed',
    defaultMessage: '无法读取备份文件，请重新选择。',
  ),
  invalidArchive(
    code: 'infra.backup.invalid_archive',
    defaultMessage: '备份压缩包无效或已损坏，请重新选择。',
  ),
  writeFailed(
    code: 'infra.backup.write_failed',
    defaultMessage: '无法保存备份，请重试或选择其他保存位置。',
  );

  const _BackupArchiveErrorCode({
    required this.code,
    required this.defaultMessage,
  });

  @override
  final String code;

  @override
  final String defaultMessage;
}

class PlatformBackupArchive implements BackupArchivePort {
  const PlatformBackupArchive({BackupZipCodec codec = const BackupZipCodec()})
    : _codec = codec;
  final BackupZipCodec _codec;

  @override
  Future<bool> save(BackupPackage package) async {
    final Uint8List bytes;
    try {
      bytes = _codec.encode(package);
    } on BackupValidationException {
      rethrow;
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        _BackupArchiveErrorCode.compressFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    try {
      final savedPath = await FilePicker.saveFile(
        dialogTitle: '保存备份',
        fileName:
            'smartflow-backup-${_timestamp(package.manifest.createdAt.toLocal())}.zip',
        mimeType: 'application/zip',
        bytes: bytes,
      );
      _logger.info(
        savedPath == null
            ? 'Backup export canceled.'
            : 'Backup export completed.',
      );
      return savedPath != null;
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        _BackupArchiveErrorCode.writeFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }

  @override
  Future<BackupPackage?> pick() async {
    final List<PlatformFile> files;
    try {
      files = await FilePicker.pickFiles(
        dialogTitle: '选择 smartflow-backup ZIP 文件',
        type: FileType.custom,
        allowedExtensions: const ['zip'],
      );
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        _BackupArchiveErrorCode.pickerFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    if (files.isEmpty) return null;
    final Uint8List bytes;
    try {
      bytes = await files.single.readAsBytes();
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        _BackupArchiveErrorCode.readFailed,
        cause: error,
        stackTrace: stackTrace,
      );
    }
    try {
      return _codec.decode(bytes);
    } on Exception catch (error, stackTrace) {
      throw InfrastructureException(
        _BackupArchiveErrorCode.invalidArchive,
        cause: error,
        stackTrace: stackTrace,
      );
    }
  }
}

String _timestamp(DateTime value) {
  String twoDigits(int number) => number.toString().padLeft(2, '0');

  return '${value.year.toString().padLeft(4, '0')}'
      '${twoDigits(value.month)}${twoDigits(value.day)}'
      '${twoDigits(value.hour)}${twoDigits(value.minute)}${twoDigits(value.second)}';
}
