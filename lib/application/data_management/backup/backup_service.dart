import 'dart:async';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../../core/error/app_error_code.dart';
import '../../../core/money/currency.dart';
import '../../../core/error/app_exception.dart';
import '../../shared/transaction_runner.dart';
import 'backup_models.dart';
import 'backup_package_codec.dart';

abstract interface class BackupSnapshotGateway {
  int get schemaVersion;

  Future<BackupSnapshot> readSnapshot();

  /// Decodes all rows and checks storage constraints without changing live data.
  Future<BackupSnapshotReplacement> prepareSnapshot(BackupSnapshot snapshot);
}

abstract interface class BackupSnapshotReplacement {
  BackupSnapshot get snapshot;

  /// Replaces selected logical tables inside the application-owned transaction.
  /// Select [BackupTables.preferences] to replace the user preference namespace.
  Future<void> apply(Set<String> tables);
}

enum _BackupErrorCode implements AppErrorCode {
  currentChanged(
    code: 'backup.current_changed',
    defaultMessage: '当前数据已变化，请重新检查备份差异并确认恢复。',
  ),
  assetsUnsupported(
    code: 'backup.assets_unsupported',
    defaultMessage: '当前运行环境无法恢复备份中的用户图标。',
  ),
  rollbackFailed(
    code: 'backup.rollback_failed',
    defaultMessage: '恢复失败，且用户图标无法回滚，请查看日志了解原因。',
  );

  const _BackupErrorCode({required this.code, required this.defaultMessage});

  @override
  final String code;
  @override
  final String defaultMessage;
}

/// A single-use, validated restore. Close it after confirmation or cancellation.
class RestorePlan {
  RestorePlan._({
    required BackupService owner,
    required this.diff,
    required BackupSnapshotReplacement replacement,
    required BackupSnapshot baseline,
    required Map<String, Uint8List> baselineAssets,
    BackupAssetReplacement? assets,
  }) : _owner = owner,
       _replacement = replacement,
       _baseline = baseline,
       _baselineAssets = _copyFiles(baselineAssets),
       _assets = assets;

  final BackupDiff diff;
  final BackupService _owner;
  final BackupSnapshotReplacement _replacement;
  final BackupSnapshot _baseline;
  final Map<String, Uint8List> _baselineAssets;
  final BackupAssetReplacement? _assets;
  Completer<void>? _finished;
  Future<void>? _closing;

  void _begin(BackupService owner) {
    if (!identical(owner, _owner)) {
      throw BusinessException(_BackupErrorCode.currentChanged);
    }
    if (_finished != null || _closing != null) {
      throw StateError(
        'RestorePlan is closed, used, or belongs to another use case.',
      );
    }
    _finished = Completer<void>();
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    await _finished?.future;
    await _assets?.close();
  }

  static Map<String, Uint8List> _copyFiles(Map<String, Uint8List> files) =>
      Map.unmodifiable({
        for (final entry in files.entries)
          entry.key: Uint8List.fromList(entry.value).asUnmodifiableView(),
      });
}

/// Preserves stored facts and owns restore preparation, confirmation and commit.
class BackupService {
  BackupService({
    required Currency baseCurrency,
    required BackupSnapshotGateway gateway,
    required TransactionRunner transactionRunner,
    this.appVersion = 'unknown',
    BackupAssetStore? assets,
    Uuid? idGenerator,
  }) : _baseCurrency = baseCurrency,
       _gateway = gateway,
       _transactionRunner = transactionRunner,
       _assets = assets,
       _idGenerator = idGenerator ?? const Uuid();

  final Currency _baseCurrency;
  final BackupSnapshotGateway _gateway;
  final TransactionRunner _transactionRunner;
  final BackupAssetStore? _assets;
  final Uuid _idGenerator;
  final String appVersion;
  String get baseCurrency => _baseCurrency.code;
  int get minorUnit => _baseCurrency.digits;

  Future<BackupPackage> export({DateTime? createdAt}) async {
    final (snapshot, assets) = await _readCurrent();
    return BackupPackageCodec.encode(
      snapshot,
      assets: assets,
      appVersion: appVersion,
      schemaVersion: _gateway.schemaVersion,
      baseCurrency: baseCurrency,
      minorUnit: minorUnit,
      createdAt: createdAt ?? DateTime.now(),
      backupId: _idGenerator.v4(),
    );
  }

  Future<RestorePlan> prepareRestore(BackupPackage package) async {
    if (package.manifest.baseCurrency != baseCurrency ||
        package.manifest.minorUnit != minorUnit) {
      throw const BackupValidationException('备份本位币或金额精度与当前账务配置不一致。');
    }
    final content = BackupPackageCodec.decode(package);
    final replacement = await _gateway.prepareSnapshot(content.snapshot);
    if (content.assets.isNotEmpty && _assets == null) {
      throw BusinessException(_BackupErrorCode.assetsUnsupported);
    }
    final (current, currentAssets) = await _readCurrent();
    final diff = BackupDiff.compare(
      current,
      replacement.snapshot,
      currentAssets: currentAssets,
      incomingAssets: content.assets,
    );
    final stagedAssets = diff.itemFor(BackupDiff.businessIcons).total > 0
        ? await _assets?.prepareBackupFiles(content.assets)
        : null;
    try {
      return RestorePlan._(
        owner: this,
        diff: diff,
        replacement: replacement,
        baseline: current,
        baselineAssets: currentAssets,
        assets: stagedAssets,
      );
    } catch (_) {
      await stagedAssets?.close();
      rethrow;
    }
  }

  Future<BackupDiff> restore(RestorePlan plan) async {
    plan._begin(this);
    try {
      return await _withAssetsExclusive(() async {
        try {
          return await _transactionRunner.run(() async {
            final current = await _gateway.readSnapshot();
            final currentAssets =
                await _assets?.exportBackupFiles() ??
                const <String, Uint8List>{};
            if (!BackupDiff.compare(
              plan._baseline,
              current,
              currentAssets: plan._baselineAssets,
              incomingAssets: currentAssets,
            ).isNoop) {
              throw BusinessException(_BackupErrorCode.currentChanged);
            }
            final tables = {
              for (final item in plan.diff.items)
                if (item.total > 0 && item.table != BackupDiff.businessIcons)
                  item.table,
            };
            if (tables.isNotEmpty) await plan._replacement.apply(tables);
            await plan._assets?.activate();
            return plan.diff;
          });
        } catch (error, stackTrace) {
          try {
            await plan._assets?.rollback();
          } catch (rollbackError, rollbackStackTrace) {
            throw InfrastructureException(
              _BackupErrorCode.rollbackFailed,
              cause: rollbackError,
              stackTrace: rollbackStackTrace,
            );
          }
          Error.throwWithStackTrace(error, stackTrace);
        }
      });
    } finally {
      plan._finished!.complete();
      await plan.close();
    }
  }

  Future<(BackupSnapshot, Map<String, Uint8List>)> _readCurrent() =>
      _withAssetsExclusive(
        () => _transactionRunner.run(
          () async => (
            await _gateway.readSnapshot(),
            await _assets?.exportBackupFiles() ?? const <String, Uint8List>{},
          ),
        ),
      );

  Future<T> _withAssetsExclusive<T>(Future<T> Function() action) =>
      _assets?.runExclusive(action) ?? action();
}
