import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../../../application/data_management/backup/backup_models.dart';

/// Uses the same capacity and path rules for ZIP export and import.
class BackupZipCodec {
  const BackupZipCodec({
    this.maxEntries = 4096,
    this.maxBytes = 512 * 1024 * 1024,
    this.maxFileBytes = 128 * 1024 * 1024,
  });

  final int maxEntries;
  final int maxBytes;
  final int maxFileBytes;

  Uint8List encode(BackupPackage package) {
    if (package.files.containsKey('manifest.json')) {
      throw const BackupValidationException('备份资源不能覆盖 manifest.json。');
    }
    final files = {
      ...package.files,
      'manifest.json': Uint8List.fromList(
        utf8.encode('${package.manifest.encode()}\n'),
      ),
    };
    _ensureCapacity(files.length, files.values.map((bytes) => bytes.length));
    final archive = Archive();
    for (final entry in files.entries) {
      _ensurePath(entry.key);
      archive.add(ArchiveFile.bytes(entry.key, entry.value));
    }
    final bytes = ZipEncoder().encodeBytes(archive);
    if (bytes.length > maxBytes) {
      throw const BackupValidationException('备份 ZIP 文件大小超过限制。');
    }
    return bytes;
  }

  BackupPackage decode(Uint8List bytes) {
    if (bytes.length > maxBytes) {
      throw const BackupValidationException('备份 ZIP 文件大小超过限制。');
    }
    final directory = ZipDirectory();
    try {
      directory.read(InputMemoryStream(bytes));
    } on RangeError {
      throw const BackupValidationException('备份 ZIP 文件不完整。');
    }
    final headers = directory.fileHeaders;
    _ensureCapacity(
      headers.length,
      headers.map((header) => header.uncompressedSize),
    );
    final paths = <String>{};
    final files = <String, Uint8List>{};
    for (final header in headers) {
      final isDirectory = header.filename.endsWith('/');
      final name = isDirectory
          ? header.filename.substring(0, header.filename.length - 1)
          : header.filename;
      _ensurePath(name);
      if (!paths.add(name)) {
        throw const BackupValidationException('备份 ZIP 包含重复文件路径。');
      }
      if (((header.externalFileAttributes >> 16) & 0xf000) == 0xa000) {
        throw const BackupValidationException('备份 ZIP 不能包含符号链接。');
      }
      if (isDirectory) continue;
      final content = ArchiveFile.file(
        name,
        header.uncompressedSize,
        header.file!,
      ).readBytes();
      if (content == null ||
          content.length != header.uncompressedSize ||
          getCrc32(content) != header.crc32) {
        throw const BackupValidationException('备份 ZIP 文件内容校验失败。');
      }
      files[name] = content;
    }
    final manifest = files.remove('manifest.json');
    if (manifest == null) {
      throw const BackupValidationException('备份缺少 manifest.json。');
    }
    return BackupPackage(
      manifest: BackupManifest.fromJson(jsonDecode(utf8.decode(manifest))),
      files: files,
    );
  }

  void _ensureCapacity(int count, Iterable<int> sizes) {
    if (count > maxEntries) {
      throw const BackupValidationException('备份 ZIP 文件数量超过限制。');
    }
    var total = 0;
    for (final size in sizes) {
      if (size < 0 || size > maxFileBytes || (total += size) > maxBytes) {
        throw const BackupValidationException('备份 ZIP 解压大小超过限制。');
      }
    }
  }

  void _ensurePath(String path) {
    if (path.isEmpty ||
        path.startsWith('/') ||
        path.contains('\\') ||
        path.contains('\u0000') ||
        path
            .split('/')
            .any((part) => part.isEmpty || part == '.' || part == '..') ||
        RegExp(r'^[A-Za-z]:').hasMatch(path)) {
      throw const BackupValidationException('备份 ZIP 包含非法文件路径。');
    }
  }
}
