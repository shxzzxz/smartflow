import 'dart:convert';
import 'dart:typed_data';

import '../../../core/persistence/persistence_baseline.dart';

/// Stable logical table names and their package sections.
class BackupTables {
  static const investmentPlatforms = 'investment_platforms';
  static const investmentPlatformAccounts = 'investment_platform_accounts';
  static const investmentProducts = 'investment_products';
  static const investmentHoldings = 'investment_holdings';
  static const investmentActivities = 'investment_activities';
  static const investmentProjections = 'investment_projections';
  static const transactionBookingRates = 'transaction_booking_rates';
  BackupTables._();

  static const books = 'books';
  static const accounts = 'accounts';
  static const assetViews = 'asset_views';
  static const accountReconciliationSnapshots =
      'account_reconciliation_snapshots';
  static const transactions = 'transactions';
  static const transactionLines = 'transaction_lines';
  static const entries = 'entries';
  static const tags = 'tags';
  static const transactionTags = 'transaction_tags';
  static const counterparties = 'counterparties';
  static const budgets = 'budgets';
  static const creditLiabilityAccounts = 'credit_liability_accounts';
  static const bills = 'bills';
  static const billItems = 'bill_items';
  static const billGenerationSuppressions = 'bill_generation_suppressions';
  static const installmentProducts = 'installment_products';
  static const installmentProductStageConfigs =
      'installment_product_stage_configs';
  static const installmentStageConfigs = 'installment_stage_configs';
  static const installmentContracts = 'installment_contracts';
  static const installmentSchedules = 'installment_schedules';
  static const installmentRefundReductions = 'installment_refund_reductions';
  static const referenceRates = 'reference_rates';
  static const installmentRepricingRecords = 'installment_repricing_records';
  static const installmentRepricingConfigs = 'installment_repricing_configs';
  static const installmentInterestAdjustments =
      'installment_interest_adjustments';
  static const repayments = 'repayments';
  static const repaymentItems = 'repayment_items';
  static const importEntityMappings = 'import_entity_mappings';
  static const importBatches = 'import_batches';
  static const importBatchItems = 'import_batch_items';
  static const advanceCases = 'advance_cases';
  static const amortizationPlans = 'amortization_plans';
  static const amortizationPeriods = 'amortization_periods';
  static const amortizationRefunds = 'amortization_refunds';
  static const amortizationTerminations = 'amortization_terminations';
  static const amortizationAllocations = 'amortization_allocations';
  static const insuredPeople = 'insured_people';
  static const commercialInsurances = 'commercial_insurances';
  static const commercialInsuranceInsuredPeople =
      'commercial_insurance_insured_people';
  static const coverageResponsibilities = 'coverage_responsibilities';
  static const responsibilityPoints = 'responsibility_points';
  static const insuranceAttachments = 'insurance_attachments';
  static const socialInsurances = 'social_insurances';
  static const socialContributionRecords = 'social_contribution_records';
  static const preferences = 'preferences';

  static const _sectionByTable = <String, String>{
    investmentPlatforms: 'investment',
    investmentPlatformAccounts: 'investment',
    investmentProducts: 'investment',
    investmentHoldings: 'investment',
    investmentActivities: 'investment',
    investmentProjections: 'investment',
    books: 'ledger',
    accounts: 'ledger',
    assetViews: 'analytics',
    accountReconciliationSnapshots: 'ledger',
    transactions: 'ledger',
    transactionBookingRates: 'ledger',
    transactionLines: 'ledger',
    entries: 'ledger',
    tags: 'ledger',
    transactionTags: 'ledger',
    counterparties: 'ledger',
    budgets: 'ledger',
    creditLiabilityAccounts: 'credit',
    bills: 'credit',
    billItems: 'credit',
    billGenerationSuppressions: 'credit',
    installmentProducts: 'credit',
    installmentProductStageConfigs: 'credit',
    installmentStageConfigs: 'credit',
    installmentContracts: 'credit',
    installmentSchedules: 'credit',
    installmentRefundReductions: 'credit',
    referenceRates: 'credit',
    installmentRepricingRecords: 'credit',
    installmentRepricingConfigs: 'credit',
    installmentInterestAdjustments: 'credit',
    repayments: 'credit',
    repaymentItems: 'credit',
    importEntityMappings: 'import',
    importBatches: 'import',
    importBatchItems: 'import',
    advanceCases: 'orchestration',
    amortizationPlans: 'orchestration',
    amortizationPeriods: 'orchestration',
    amortizationRefunds: 'orchestration',
    amortizationTerminations: 'orchestration',
    amortizationAllocations: 'orchestration',
    insuredPeople: 'insurance',
    commercialInsurances: 'insurance',
    commercialInsuranceInsuredPeople: 'insurance',
    coverageResponsibilities: 'insurance',
    responsibilityPoints: 'insurance',
    insuranceAttachments: 'insurance',
    socialInsurances: 'insurance',
    socialContributionRecords: 'insurance',
  };

  static const _primaryKeys = <String, List<_BackupKeyColumn>>{
    investmentPlatformAccounts: [
      _BackupKeyColumn('platformId'),
      _BackupKeyColumn('currencyCode'),
    ],
    investmentHoldings: [_BackupKeyColumn('id')],
    investmentProjections: [
      _BackupKeyColumn('activityId'),
      _BackupKeyColumn('role'),
    ],
    transactionBookingRates: [
      _BackupKeyColumn('transactionId'),
      _BackupKeyColumn('currencyCode'),
    ],
    transactionTags: [
      _BackupKeyColumn('transactionId'),
      _BackupKeyColumn('tagId'),
    ],
    billGenerationSuppressions: [
      _BackupKeyColumn('accountId'),
      _BackupKeyColumn.integer('period'),
    ],
    referenceRates: [
      _BackupKeyColumn.integer('rateDate'),
      _BackupKeyColumn('type'),
    ],
    commercialInsuranceInsuredPeople: [
      _BackupKeyColumn('commercialInsuranceId'),
      _BackupKeyColumn('insuredPersonId'),
    ],
    socialContributionRecords: [
      _BackupKeyColumn('socialInsuranceId'),
      _BackupKeyColumn('period'),
    ],
    accountReconciliationSnapshots: [
      _BackupKeyColumn('accountId'),
      _BackupKeyColumn.integer('ledgerDateKey'),
    ],
  };

  static final all = List<String>.unmodifiable(_sectionByTable.keys);
  static final insurance = Set<String>.unmodifiable(
    _sectionByTable.entries
        .where((entry) => entry.value == 'insurance')
        .map((entry) => entry.key),
  );

  /// Insurance tables written by the v9 backup contract.
  static const insuranceV9 = <String>{
    'insured_people',
    'commercial_insurances',
    'commercial_insurance_insured_people',
    'coverage_responsibilities',
    'responsibility_points',
    'insurance_attachments',
    'social_medical_insurances',
    'social_medical_contribution_records',
    'social_pension_insurances',
    'social_pension_contribution_records',
  };

  static bool accepts(String table) =>
      table == preferences ||
      table == 'account_groups' ||
      table == 'investment_platform_products' ||
      _sectionByTable.containsKey(table) ||
      insuranceV9.contains(table);

  static String sectionFor(String table) {
    final section = _sectionByTable[table];
    if (section != null) return section;
    if (table == 'account_groups') return 'ledger';
    if (insuranceV9.contains(table)) return 'insurance';
    throw ArgumentError('Unknown backup table: $table');
  }
}

/// Stable JSON names for current enum fields and their discriminators.
abstract final class BackupFields {
  static const stageKind = 'stageKind';
  static const repaymentMethod = 'repaymentMethod';
  static const ratePeriod = 'ratePeriod';
  static const accrual = 'accrual';
  static const amountAlgorithm = 'amountAlgorithm';
  static const inPeriodRepricingPolicy = 'inPeriodRepricingPolicy';
  static const tailDifference = 'tailDifference';
  static const accountType = 'accountType';
  static const accountSubtype = 'accountSubtype';
  static const systemKey = 'systemKey';
  static const source = 'source';
  static const businessPurpose = 'businessPurpose';
  static const sourceKind = 'sourceKind';
  static const role = 'role';
  static const direction = 'direction';
  static const kind = 'kind';
  static const status = 'status';
  static const itemType = 'itemType';
  static const billingState = 'billingState';
  static const installmentType = 'installmentType';
  static const rounding = 'rounding';
  static const rateType = 'rateType';
  static const referenceRateType = 'referenceRateType';
  static const type = 'type';
  static const repaymentType = 'repaymentType';
  static const targetType = 'targetType';
  static const entityKind = 'entityKind';
  static const scenario = 'scenario';
  static const trackingMode = 'trackingMode';
  static const cadenceUnit = 'cadenceUnit';
  static const subjectType = 'subjectType';
  static const dimension = 'dimension';
  static const category = 'category';
  static const premiumFrequency = 'premiumFrequency';
  static const relationship = 'relationship';
  static const gender = 'gender';
  static const avatarPreset = 'avatarPreset';
  static const insuranceType = 'insuranceType';
  static const participantType = 'participantType';
  static const ownerType = 'ownerType';
  static const dayCount = 'dayCount';
  static const pricingMethod = 'pricingMethod';
}

typedef BackupJson = Map<String, Object?>;

/// Serialized backup package passed between the application use case and the
/// platform-specific storage adapter. The application layer never needs to
/// know whether it is backed by a directory, ZIP archive, or another store.
class BackupPackage {
  BackupPackage({required this.manifest, required Map<String, Uint8List> files})
    : files = Map.unmodifiable({
        for (final entry in files.entries)
          entry.key: Uint8List.fromList(entry.value).asUnmodifiableView(),
      });

  final BackupManifest manifest;
  final Map<String, Uint8List> files;
}

abstract interface class BackupAssetStore {
  /// Serializes live resource reads and writes, including the restore commit.
  Future<T> runExclusive<T>(Future<T> Function() action);

  Future<Map<String, Uint8List>> exportBackupFiles();

  Future<BackupAssetReplacement> prepareBackupFiles(
    Map<String, Uint8List> files,
  );
}

abstract interface class BackupAssetReplacement {
  /// Switches to staged files while retaining the previous resources.
  Future<void> activate();

  Future<void> rollback();

  /// Cleans staging/previous files. Cleanup cannot undo a committed restore.
  Future<void> close();
}

class BackupSnapshot {
  BackupSnapshot({
    Map<String, Iterable<BackupJson>> tables = const {},
    Map<String, Object?> preferences = const {},
  }) : tables = Map.unmodifiable({
         for (final entry in tables.entries)
           entry.key: List<BackupJson>.unmodifiable(
             entry.value.map(_freezeJson),
           ),
       }),
       preferences = _freezeJson(preferences);

  final Map<String, List<BackupJson>> tables;
  final Map<String, Object?> preferences;

  List<BackupJson> rows(String table) => tables[table] ?? const [];

  BackupSnapshot copyWith({
    Map<String, Iterable<BackupJson>>? tables,
    Map<String, Object?>? preferences,
  }) {
    return BackupSnapshot(
      tables: tables ?? this.tables,
      preferences: preferences ?? this.preferences,
    );
  }
}

class BackupFileDescriptor {
  const BackupFileDescriptor({
    required this.path,
    required this.table,
    required this.rowCount,
    required this.byteCount,
    required this.sha256,
  });

  final String path;
  final String table;
  final int rowCount;
  final int byteCount;
  final String sha256;

  BackupJson toJson() => {
    'path': path,
    'table': table,
    'rowCount': rowCount,
    'byteCount': byteCount,
    'sha256': sha256,
  };

  factory BackupFileDescriptor.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid backup file entry.');
    }
    final map = _stringMap(value, 'Invalid backup file entry.');
    final path = _requiredString(map, 'path');
    final table = _requiredString(map, 'table');
    if (!BackupTables.accepts(table) ||
        path.contains('..') ||
        path.contains('\u0000') ||
        path.startsWith('/') ||
        path.startsWith('\\') ||
        RegExp(r'^[A-Za-z]:').hasMatch(path)) {
      throw const FormatException('Invalid backup file path or table.');
    }
    final rowCount = _requiredInt(map, 'rowCount');
    final byteCount = _requiredInt(map, 'byteCount');
    final sha256 = _requiredString(map, 'sha256').toLowerCase();
    if (rowCount < 0 ||
        byteCount < 0 ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256)) {
      throw const FormatException('Invalid backup file metadata.');
    }
    return BackupFileDescriptor(
      path: path,
      table: table,
      rowCount: rowCount,
      byteCount: byteCount,
      sha256: sha256,
    );
  }
}

class BackupAssetDescriptor {
  const BackupAssetDescriptor({
    required this.path,
    required this.byteCount,
    required this.sha256,
  });

  final String path;
  final int byteCount;
  final String sha256;

  BackupJson toJson() => {
    'path': path,
    'byteCount': byteCount,
    'sha256': sha256,
  };

  factory BackupAssetDescriptor.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid backup asset entry.');
    }
    final map = _stringMap(value, 'Invalid backup asset entry.');
    final path = _requiredString(map, 'path');
    if (_isUnsafeRelativePath(path)) {
      throw const FormatException('Invalid backup asset path.');
    }
    final byteCount = _requiredInt(map, 'byteCount');
    final sha256 = _requiredString(map, 'sha256').toLowerCase();
    if (byteCount < 0 || !RegExp(r'^[0-9a-f]{64}$').hasMatch(sha256)) {
      throw const FormatException('Invalid backup asset metadata.');
    }
    return BackupAssetDescriptor(
      path: path,
      byteCount: byteCount,
      sha256: sha256,
    );
  }
}

class BackupManifest {
  const BackupManifest({
    required this.formatVersion,
    required this.backupSchemaVersion,
    required this.appVersion,
    required this.schemaVersion,
    required this.createdAt,
    required this.baseCurrency,
    required this.minorUnit,
    required this.backupId,
    required this.files,
    this.assetFiles = const [],
    this.encryption,
  });

  /// Current package structure. Format 3 remains readable without assets.
  static const currentFormatVersion = 4;
  static const minimumSupportedFormatVersion =
      PersistenceBaseline.backupFormatVersion;

  /// Current logical data contract.
  ///
  /// This is independent from the database schema version and only changes
  /// when exported tables, fields or wire codes change.
  static const currentBackupSchemaVersion = 24;
  static const minimumSupportedBackupSchemaVersion =
      PersistenceBaseline.backupSchemaVersion;

  final int formatVersion;
  final int backupSchemaVersion;
  final String appVersion;

  /// Database schema that produced this backup. This is diagnostic metadata;
  /// restore compatibility is determined by [backupSchemaVersion].
  final int schemaVersion;
  final DateTime createdAt;
  final String baseCurrency;
  final int minorUnit;
  final String backupId;
  final List<BackupFileDescriptor> files;
  final List<BackupAssetDescriptor> assetFiles;
  final Map<String, Object?>? encryption;

  BackupJson toJson() => {
    'formatVersion': formatVersion,
    'backupSchemaVersion': backupSchemaVersion,
    'appVersion': appVersion,
    'schemaVersion': schemaVersion,
    'createdAt': createdAt.toUtc().toIso8601String(),
    'baseCurrency': baseCurrency,
    'minorUnit': minorUnit,
    'backupId': backupId,
    'requiredFiles': files.map((file) => file.toJson()).toList(),
    'assetFiles': assetFiles.map((file) => file.toJson()).toList(),
    if (encryption != null) 'encryption': encryption,
  };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory BackupManifest.fromJson(Object? value) {
    if (value is! Map) {
      throw const FormatException('Backup manifest must be an object.');
    }
    final map = _stringMap(value, 'Backup manifest must be an object.');
    final filesValue = map['requiredFiles'];
    if (filesValue is! List) {
      throw const FormatException('Backup manifest is missing requiredFiles.');
    }
    final formatVersion = _requiredInt(map, 'formatVersion');
    if (formatVersion < minimumSupportedFormatVersion ||
        formatVersion > currentFormatVersion) {
      throw FormatException(
        'Backup format $formatVersion is not supported; '
        'this build supports format '
        '$minimumSupportedFormatVersion..$currentFormatVersion.',
      );
    }
    final backupSchemaVersion = _requiredInt(map, 'backupSchemaVersion');
    if (backupSchemaVersion < 1) {
      throw const FormatException('Invalid backup schema version.');
    }
    final createdAt = DateTime.tryParse(_requiredString(map, 'createdAt'));
    if (createdAt == null) {
      throw const FormatException('Invalid backup creation time.');
    }
    final baseCurrency = _requiredString(map, 'baseCurrency').toUpperCase();
    final minorUnit = _requiredInt(map, 'minorUnit');
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(baseCurrency) ||
        minorUnit < 0 ||
        minorUnit > 8) {
      throw const FormatException('Invalid backup currency metadata.');
    }
    final encryptionValue = map['encryption'];
    if (encryptionValue != null && encryptionValue is! Map) {
      throw const FormatException('Invalid backup encryption metadata.');
    }
    final files = filesValue
        .map(BackupFileDescriptor.fromJson)
        .toList(growable: false);
    if (files.map((file) => file.path).toSet().length != files.length) {
      throw const FormatException('Backup manifest contains duplicate files.');
    }
    final assetFilesValue = map['assetFiles'];
    if (formatVersion >= currentFormatVersion && assetFilesValue is! List) {
      throw const FormatException('Backup manifest is missing assetFiles.');
    }
    final assetFiles = assetFilesValue == null
        ? const <BackupAssetDescriptor>[]
        : (assetFilesValue as List)
              .map(BackupAssetDescriptor.fromJson)
              .toList(growable: false);
    if (assetFiles.map((file) => file.path).toSet().length !=
        assetFiles.length) {
      throw const FormatException(
        'Backup manifest contains duplicate asset files.',
      );
    }
    final filePaths = files.map((file) => file.path).toSet();
    if (assetFiles.any((file) => filePaths.contains(file.path))) {
      throw const FormatException(
        'Backup manifest reuses a data file path for an asset.',
      );
    }
    final schemaVersion = _requiredInt(map, 'schemaVersion');
    if (schemaVersion < 1) {
      throw const FormatException('Invalid source database schema version.');
    }
    return BackupManifest(
      formatVersion: formatVersion,
      backupSchemaVersion: backupSchemaVersion,
      appVersion: _requiredString(map, 'appVersion'),
      schemaVersion: schemaVersion,
      createdAt: createdAt,
      baseCurrency: baseCurrency,
      minorUnit: minorUnit,
      backupId: _requiredString(map, 'backupId'),
      files: files,
      assetFiles: assetFiles,
      encryption: (encryptionValue as Map?)?.cast<String, Object?>(),
    );
  }
}

class BackupDiffItem {
  const BackupDiffItem({
    required this.table,
    required this.added,
    required this.removed,
    required this.changed,
  });

  final String table;
  final int added;
  final int removed;
  final int changed;

  int get total => added + removed + changed;
}

class BackupBusinessDiffItem {
  const BackupBusinessDiffItem({
    required this.businessArea,
    required this.added,
    required this.removed,
    required this.changed,
  });

  final String businessArea;
  final int added;
  final int removed;
  final int changed;

  int get total => added + removed + changed;
}

class BackupDiff {
  const BackupDiff(this.items);

  static const businessIcons = 'business_icons';

  final List<BackupDiffItem> items;

  bool get isNoop => items.every((item) => item.total == 0);

  int get addedCount => items.fold(0, (sum, item) => sum + item.added);
  int get removedCount => items.fold(0, (sum, item) => sum + item.removed);
  int get changedCount => items.fold(0, (sum, item) => sum + item.changed);

  List<BackupBusinessDiffItem> get businessItems {
    final grouped = <String, List<int>>{};
    String area(String table) {
      if (table == BackupTables.accounts || table == 'account_groups') {
        return '账户';
      }
      if (table == BackupTables.transactions ||
          table == BackupTables.transactionLines ||
          table == BackupTables.entries ||
          table == BackupTables.transactionTags ||
          table == BackupTables.counterparties ||
          table == BackupTables.books) {
        return '交易组';
      }
      if (table == BackupTables.budgets) return '预算';
      if (table == BackupTables.assetViews) return '分析视图';
      if (table == businessIcons) return '用户图标';
      if (table == BackupTables.accountReconciliationSnapshots) return '对账快照';
      if (BackupTables.insurance.contains(table)) return '保险';
      if (table == BackupTables.advanceCases) return '垫付编排';
      if (table.startsWith('amortization_')) {
        return '摊销计划';
      }
      if (table == BackupTables.importBatches ||
          table == BackupTables.importBatchItems ||
          table == BackupTables.importEntityMappings) {
        return '导入批次';
      }
      if (table == BackupTables.bills || table == BackupTables.billItems) {
        return '账单';
      }
      if (table == BackupTables.installmentProducts) return '分期产品';
      if (table == BackupTables.installmentProductStageConfigs) return '产品阶段配置';
      if (table == BackupTables.installmentStageConfigs) return '分期阶段';
      if (table == BackupTables.referenceRates) return '参考利率历史';
      if (table == BackupTables.installmentRepricingRecords) return '贷款重定价';
      if (table == BackupTables.installmentRepricingConfigs) return '阶段重定价配置';
      if (table == BackupTables.installmentInterestAdjustments) return '合同利息调整';
      if (table == BackupTables.installmentContracts ||
          table == BackupTables.installmentSchedules ||
          table == BackupTables.installmentRefundReductions ||
          table == BackupTables.repayments ||
          table == BackupTables.repaymentItems ||
          table == BackupTables.creditLiabilityAccounts ||
          table == BackupTables.billGenerationSuppressions) {
        return '信贷合同';
      }
      return table;
    }

    for (final item in items) {
      final values = grouped.putIfAbsent(area(item.table), () => [0, 0, 0]);
      values[0] += item.added;
      values[1] += item.removed;
      values[2] += item.changed;
    }
    return [
      for (final entry in grouped.entries)
        BackupBusinessDiffItem(
          businessArea: entry.key,
          added: entry.value[0],
          removed: entry.value[1],
          changed: entry.value[2],
        ),
    ];
  }

  BackupDiffItem itemFor(String table) => items.firstWhere(
    (item) => item.table == table,
    orElse: () =>
        BackupDiffItem(table: table, added: 0, removed: 0, changed: 0),
  );

  String get summary => isNoop
      ? '数据完全一致，无需恢复。'
      : businessItems
            .where((item) => item.total > 0)
            .map(
              (item) =>
                  '${item.businessArea}新增 ${item.added} 项、删除 ${item.removed} 项、修改 ${item.changed} 项',
            )
            .join('；');

  static BackupDiff compare(
    BackupSnapshot current,
    BackupSnapshot incoming, {
    Map<String, List<int>> currentAssets = const {},
    Map<String, List<int>> incomingAssets = const {},
  }) {
    final result = <BackupDiffItem>[];
    for (final table in BackupTables.all) {
      final currentById = indexBackupRows(current.rows(table), table);
      final incomingById = indexBackupRows(incoming.rows(table), table);
      var added = 0;
      var removed = 0;
      var changed = 0;
      for (final id in incomingById.keys) {
        if (!currentById.containsKey(id)) {
          added++;
        } else if (_canonical(currentById[id]!) !=
            _canonical(incomingById[id]!)) {
          changed++;
        }
      }
      for (final id in currentById.keys) {
        if (!incomingById.containsKey(id)) removed++;
      }
      result.add(
        BackupDiffItem(
          table: table,
          added: added,
          removed: removed,
          changed: changed,
        ),
      );
    }
    final currentPreferences = current.preferences;
    final incomingPreferences = incoming.preferences;
    final currentKeys = currentPreferences.keys.toSet();
    final incomingKeys = incomingPreferences.keys.toSet();
    final addedPreferences = incomingKeys.difference(currentKeys).length;
    final removedPreferences = currentKeys.difference(incomingKeys).length;
    final changedPreferences = incomingKeys
        .intersection(currentKeys)
        .where(
          (key) =>
              _canonical(currentPreferences[key]) !=
              _canonical(incomingPreferences[key]),
        )
        .length;
    if (addedPreferences + removedPreferences + changedPreferences > 0) {
      result.add(
        BackupDiffItem(
          table: BackupTables.preferences,
          added: addedPreferences,
          removed: removedPreferences,
          changed: changedPreferences,
        ),
      );
    }
    final currentAssetKeys = currentAssets.keys.toSet();
    final incomingAssetKeys = incomingAssets.keys.toSet();
    final addedAssets = incomingAssetKeys.difference(currentAssetKeys).length;
    final removedAssets = currentAssetKeys.difference(incomingAssetKeys).length;
    final changedAssets = incomingAssetKeys
        .intersection(currentAssetKeys)
        .where((key) => !_bytesEqual(currentAssets[key]!, incomingAssets[key]!))
        .length;
    if (addedAssets + removedAssets + changedAssets > 0) {
      result.add(
        BackupDiffItem(
          table: businessIcons,
          added: addedAssets,
          removed: removedAssets,
          changed: changedAssets,
        ),
      );
    }
    return BackupDiff(List.unmodifiable(result));
  }
}

class BackupValidationException implements Exception {
  const BackupValidationException(this.message);

  final String message;

  @override
  String toString() => 'BackupValidationException: $message';
}

BackupJson _freezeJson(BackupJson value) => Map.unmodifiable({
  for (final entry in value.entries) entry.key: _freezeValue(entry.value),
});

Object? _freezeValue(Object? value) {
  if (value is Map<String, Object?>) return _freezeJson(value);
  if (value is List) return List<Object?>.unmodifiable(value.map(_freezeValue));
  return value;
}

String _requiredString(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Backup field "$key" must be a non-empty string.');
  }
  return value;
}

Map<String, Object?> _stringMap(Map value, String message) {
  if (value.keys.any((key) => key is! String)) {
    throw FormatException(message);
  }
  return {for (final entry in value.entries) entry.key as String: entry.value};
}

int _requiredInt(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value is int) return value;
  if (value is num && value == value.roundToDouble()) return value.toInt();
  throw FormatException('Backup field "$key" must be an integer.');
}

bool _isUnsafeRelativePath(String value) {
  return value.isEmpty ||
      value.startsWith('/') ||
      value.startsWith('\\') ||
      value.contains('\u0000') ||
      value.contains('\\') ||
      value.split('/').contains('..') ||
      RegExp(r'^[A-Za-z]:').hasMatch(value);
}

bool _bytesEqual(List<int> left, List<int> right) {
  if (left.length != right.length) return false;
  for (var index = 0; index < left.length; index++) {
    if (left[index] != right[index]) return false;
  }
  return true;
}

class _BackupKeyColumn {
  const _BackupKeyColumn(this.name) : isInteger = false;
  const _BackupKeyColumn.integer(this.name) : isInteger = true;
  final String name;
  final bool isInteger;
  bool accepts(Object? value) =>
      isInteger ? value is int : value is String && value.isNotEmpty;
}

/// Logical primary keys, including composite keys, for snapshot comparison.
Map<String, BackupJson> indexBackupRows(
  Iterable<BackupJson> rows,
  String table,
) {
  final columns =
      BackupTables._primaryKeys[table] ?? const [_BackupKeyColumn('id')];
  final result = <String, BackupJson>{};
  for (final row in rows) {
    if (columns.any((column) => !column.accepts(row[column.name]))) {
      throw BackupValidationException('表 $table 存在无效主键。');
    }
    final identity = jsonEncode([
      for (final column in columns) row[column.name],
    ]);
    if (result.containsKey(identity)) {
      throw BackupValidationException('表 $table 存在重复主键。');
    }
    result[identity] = row;
  }
  return result;
}

String _canonical(Object? value) {
  if (value is Map) {
    final entries = value.entries.toList()
      ..sort((a, b) => a.key.toString().compareTo(b.key.toString()));
    return '{${entries.map((entry) => '${jsonEncode(entry.key.toString())}:${_canonical(entry.value)}').join(',')}}';
  }
  if (value is Iterable) return '[${value.map(_canonical).join(',')}]';
  return jsonEncode(value);
}
