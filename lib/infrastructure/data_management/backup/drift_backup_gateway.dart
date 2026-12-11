import 'package:smartflow/core/money/currency.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

import '../../../application/data_management/backup/backup_models.dart';
import '../../../application/data_management/backup/backup_booking_facts.dart';
import '../../../application/data_management/backup/backup_service.dart';
import '../../database/app_database.dart';

/// One storage binding per logical table, reused for reads, decoding and writes.
class DriftBackupGateway implements BackupSnapshotGateway {
  DriftBackupGateway(this.database, {required this.baseCurrency});

  final Currency baseCurrency;

  final AppDatabase database;

  @override
  int get schemaVersion => database.schemaVersion;

  @override
  Future<BackupSnapshot> readSnapshot() => database.transaction(() async {
    final tables = <String, Iterable<BackupJson>>{};
    for (final binding in _tables) {
      tables[binding.name] = await binding.read(database);
    }
    final metadata = await (database.select(
      database.appMetadata,
    )..where((row) => row.key.like('settings.%'))).get();
    return BackupSnapshot(
      tables: tables,
      preferences: {for (final row in metadata) row.key: row.value},
    );
  });

  @override
  Future<BackupSnapshotReplacement> prepareSnapshot(
    BackupSnapshot snapshot,
  ) async {
    final prepared = [
      for (final table in _tables)
        table.prepare(database, snapshot.rows(table.name)),
    ];
    final normalized = BackupSnapshot(
      tables: {for (final table in prepared) table.name: table.rows},
      preferences: snapshot.preferences,
    );
    validateBackupBookingFacts(normalized, baseCurrency: baseCurrency);
    final temporaryDatabase = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    try {
      await temporaryDatabase.transaction(
        () => _write(temporaryDatabase, prepared, normalized.preferences),
      );
    } on SqliteException catch (error) {
      if (error.resultCode != 19) rethrow;
      throw const BackupValidationException('备份数据不满足当前存储约束。');
    } on InvalidDataException {
      throw const BackupValidationException('备份数据不满足当前存储字段约束。');
    } finally {
      await temporaryDatabase.close();
    }
    return _SnapshotReplacement(database, prepared, normalized);
  }
}

final List<_BackupTable<DataClass>> _tables = [
  _BackupTable(
    BackupTables.investmentPlatforms,
    (db) => db.investmentPlatforms,
    InvestmentPlatformRow.fromJson,
  ),
  _BackupTable(
    BackupTables.investmentPlatformAccounts,
    (db) => db.investmentPlatformAccounts,
    InvestmentPlatformAccountRow.fromJson,
  ),
  _BackupTable(
    BackupTables.investmentProducts,
    (db) => db.investmentProducts,
    InvestmentProductRow.fromJson,
  ),
  _BackupTable(
    BackupTables.investmentHoldings,
    (db) => db.investmentHoldings,
    InvestmentHoldingRow.fromJson,
  ),
  _BackupTable(
    BackupTables.investmentActivities,
    (db) => db.investmentActivities,
    InvestmentActivityRow.fromJson,
  ),
  _BackupTable(
    BackupTables.investmentProjections,
    (db) => db.investmentProjections,
    InvestmentProjectionRow.fromJson,
  ),
  _BackupTable(
    BackupTables.transactionBookingRates,
    (db) => db.transactionBookingRates,
    TransactionBookingRateRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentRepricingConfigs,
    (db) => db.installmentRepricingConfigs,
    InstallmentRepricingConfigRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentInterestAdjustments,
    (db) => db.installmentInterestAdjustments,
    InstallmentInterestAdjustmentRow.fromJson,
  ),
  _BackupTable(
    BackupTables.referenceRates,
    (db) => db.referenceRates,
    ReferenceRateRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentRepricingRecords,
    (db) => db.installmentRepricingRecords,
    InstallmentRepricingRow.fromJson,
  ),
  _BackupTable(
    BackupTables.assetViews,
    (db) => db.assetViews,
    AssetViewRow.fromJson,
  ),
  _BackupTable(BackupTables.accounts, (db) => db.accounts, AccountRow.fromJson),
  _BackupTable(
    BackupTables.accountReconciliationSnapshots,
    (db) => db.accountReconciliationSnapshots,
    AccountReconciliationSnapshotRow.fromJson,
  ),
  _BackupTable(
    BackupTables.advanceCases,
    (db) => db.advanceCases,
    AdvanceCaseRow.fromJson,
  ),
  _BackupTable(BackupTables.tags, (db) => db.tags, TagRow.fromJson),
  _BackupTable(
    BackupTables.counterparties,
    (db) => db.counterparties,
    CounterpartyRow.fromJson,
  ),
  _BackupTable(BackupTables.books, (db) => db.books, BookRow.fromJson),
  _BackupTable(
    BackupTables.transactions,
    (db) => db.transactions,
    TransactionRow.fromJson,
  ),
  _BackupTable(
    BackupTables.amortizationPlans,
    (db) => db.amortizationPlans,
    AmortizationPlanRow.fromJson,
  ),
  _BackupTable(
    BackupTables.amortizationPeriods,
    (db) => db.amortizationPeriods,
    AmortizationPeriodRow.fromJson,
  ),
  _BackupTable(
    BackupTables.amortizationRefunds,
    (db) => db.amortizationRefunds,
    AmortizationRefundRow.fromJson,
  ),
  _BackupTable(
    BackupTables.amortizationTerminations,
    (db) => db.amortizationTerminations,
    AmortizationTerminationRow.fromJson,
  ),
  _BackupTable(
    BackupTables.amortizationAllocations,
    (db) => db.amortizationAllocations,
    AmortizationAllocationRow.fromJson,
  ),
  _BackupTable(
    BackupTables.transactionLines,
    (db) => db.transactionLines,
    TransactionLineRow.fromJson,
  ),
  _BackupTable(BackupTables.entries, (db) => db.entries, EntryRow.fromJson),
  _BackupTable(
    BackupTables.transactionTags,
    (db) => db.transactionTags,
    TransactionTagRow.fromJson,
  ),
  _BackupTable(BackupTables.budgets, (db) => db.budgets, BudgetRow.fromJson),
  _BackupTable(
    BackupTables.creditLiabilityAccounts,
    (db) => db.creditLiabilityAccounts,
    CreditLiabilityAccountRow.fromJson,
  ),
  _BackupTable(BackupTables.bills, (db) => db.bills, BillRow.fromJson),
  _BackupTable(
    BackupTables.billItems,
    (db) => db.billItems,
    BillItemRow.fromJson,
  ),
  _BackupTable(
    BackupTables.billGenerationSuppressions,
    (db) => db.billGenerationSuppressions,
    BillGenerationSuppressionRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentProducts,
    (db) => db.installmentProducts,
    InstallmentProductRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentStageConfigs,
    (db) => db.installmentStageConfigs,
    InstallmentStageConfigRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentProductStageConfigs,
    (db) => db.installmentProductStageConfigs,
    InstallmentProductStageConfigRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentContracts,
    (db) => db.installmentContracts,
    InstallmentContractRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentSchedules,
    (db) => db.installmentSchedules,
    InstallmentScheduleRow.fromJson,
  ),
  _BackupTable(
    BackupTables.repayments,
    (db) => db.repayments,
    RepaymentRow.fromJson,
  ),
  _BackupTable(
    BackupTables.repaymentItems,
    (db) => db.repaymentItems,
    RepaymentItemRow.fromJson,
  ),
  _BackupTable(
    BackupTables.installmentRefundReductions,
    (db) => db.installmentRefundReductions,
    InstallmentRefundReductionRow.fromJson,
  ),
  _BackupTable(
    BackupTables.importEntityMappings,
    (db) => db.importEntityMappings,
    ImportEntityMappingRow.fromJson,
  ),
  _BackupTable(
    BackupTables.importBatches,
    (db) => db.importBatches,
    ImportBatchRow.fromJson,
  ),
  _BackupTable(
    BackupTables.importBatchItems,
    (db) => db.importBatchItems,
    ImportBatchItemRow.fromJson,
  ),
  _BackupTable(
    BackupTables.insuredPeople,
    (db) => db.insuredPeople,
    InsuredPersonRow.fromJson,
  ),
  _BackupTable(
    BackupTables.commercialInsurances,
    (db) => db.commercialInsurances,
    CommercialInsuranceRow.fromJson,
  ),
  _BackupTable(
    BackupTables.commercialInsuranceInsuredPeople,
    (db) => db.commercialInsuranceInsuredPeople,
    CommercialInsuranceInsuredPersonRow.fromJson,
  ),
  _BackupTable(
    BackupTables.coverageResponsibilities,
    (db) => db.coverageResponsibilities,
    CoverageResponsibilityRow.fromJson,
  ),
  _BackupTable(
    BackupTables.responsibilityPoints,
    (db) => db.responsibilityPoints,
    ResponsibilityPointRow.fromJson,
  ),
  _BackupTable(
    BackupTables.insuranceAttachments,
    (db) => db.insuranceAttachments,
    InsuranceAttachmentRow.fromJson,
  ),
  _BackupTable(
    BackupTables.socialInsurances,
    (db) => db.socialInsurances,
    SocialInsuranceRow.fromJson,
  ),
  _BackupTable(
    BackupTables.socialContributionRecords,
    (db) => db.socialContributionRecords,
    SocialContributionRecordRow.fromJson,
  ),
];

class _BackupTable<R extends DataClass> {
  const _BackupTable(this.name, this.table, this.decode);
  final String name;
  final TableInfo<Table, R> Function(AppDatabase) table;
  final R Function(Map<String, dynamic>) decode;

  Future<List<BackupJson>> read(AppDatabase database) async => [
    for (final row in await database.select(table(database)).get())
      row.toJson().cast<String, Object?>(),
  ];

  _PreparedTable prepare(AppDatabase database, List<BackupJson> rows) {
    final decoded = <R>[];
    try {
      for (final row in rows) {
        final value = decode(row);
        if (!table(database)
            .validateIntegrity(value as Insertable<R>, isInserting: true)
            .dataValid) {
          throw BackupValidationException('表 $name 的字段不满足存储约束。');
        }
        decoded.add(value);
      }
    } on TypeError {
      throw BackupValidationException('表 $name 的字段类型或必填字段无效。');
    } on ArgumentError {
      throw BackupValidationException('表 $name 的字段取值无效。');
    } on FormatException {
      throw BackupValidationException('表 $name 的字段格式无效。');
    }
    return _PreparedTable(
      name: name,
      rows: [for (final row in decoded) row.toJson().cast<String, Object?>()],
      delete: (database) => database.delete(table(database)).go(),
      insert: (database, batch) =>
          batch.insertAll(table(database), decoded.cast<Insertable<R>>()),
    );
  }
}

class _PreparedTable {
  const _PreparedTable({
    required this.name,
    required this.rows,
    required this.delete,
    required this.insert,
  });
  final String name;
  final List<BackupJson> rows;
  final Future<int> Function(AppDatabase) delete;
  final void Function(AppDatabase, Batch) insert;
}

class _SnapshotReplacement implements BackupSnapshotReplacement {
  const _SnapshotReplacement(this.database, this.tables, this.snapshot);
  final AppDatabase database;
  final List<_PreparedTable> tables;
  @override
  final BackupSnapshot snapshot;
  @override
  Future<void> apply(Set<String> selectedTables) => _write(
    database,
    [
      for (final table in tables)
        if (selectedTables.contains(table.name)) table,
    ],
    selectedTables.contains(BackupTables.preferences)
        ? snapshot.preferences
        : null,
  );
}

Future<void> _write(
  AppDatabase database,
  List<_PreparedTable> tables,
  Map<String, Object?>? preferences,
) async {
  for (final table in tables) {
    await table.delete(database);
  }
  if (tables.isNotEmpty) {
    await database.batch((batch) {
      for (final table in tables) {
        table.insert(database, batch);
      }
    });
  }
  if (preferences == null) return;
  await (database.delete(
    database.appMetadata,
  )..where((row) => row.key.like('settings.%'))).go();
  if (preferences.isNotEmpty) {
    await database.batch(
      (batch) => batch.insertAll(database.appMetadata, [
        for (final entry in preferences.entries)
          AppMetadataCompanion.insert(
            key: entry.key,
            value: '${entry.value}',
            updatedAt: Value(DateTime.now()),
          ),
      ]),
    );
  }
}
