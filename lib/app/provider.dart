import '../core/money/booking_rates.dart';
import 'ledger_configuration_provider.dart';
import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:logging/logging.dart';
import '../application/analytics/analytics_command_api.dart';
import '../application/analytics/analytics_query_api.dart';
import '../application/analytics/asset_view/port/asset_view_preferences_store.dart';
import '../infrastructure/analytics/repository/drift_asset_view_repository.dart';
import '../infrastructure/analytics/adapter/ledger_asset_view_references.dart';
import '../infrastructure/analytics/adapter/financial_asset_view_accounts.dart';
import '../infrastructure/analytics/adapter/ledger_asset_view_metrics_source.dart';
import '../infrastructure/analytics/drift_asset_view_preferences_store.dart';
import 'date_boundary_task.dart';
import '../domain/ledger/port/book_repository.dart';
import '../infrastructure/ledger/repository/drift_book_repository.dart';
import '../application/shared/task/foreground_task_runner.dart';
import '../application/shared/notification/notification_inbox_service.dart';
import '../application/shared/notification/notification_visibility_task.dart';
import '../feature/shared/provider/current_date_time_provider.dart';
import 'notification_providers.dart';
import '../application/credit/repayment_reminder/command/repayment_reminder_app_service.dart';
import '../application/credit/task/repayment_reminder_task.dart';
import 'financial_data_providers.dart';
import '../infrastructure/credit/repository/drift_installment_repricing_repository.dart';
import '../infrastructure/credit/repository/drift_installment_interest_adjustment_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' show Provider;

import '../core/logging/app_log_file_sink.dart';
import '../core/logging/app_log_reader.dart';
import '../infrastructure/database/database_provider.dart';
import '../infrastructure/intake/import/alipay/alipay_file_reader.dart';
import '../infrastructure/intake/import/jd/jd_file_reader.dart';
import '../infrastructure/intake/import/ledger_import_port.dart';
import '../infrastructure/intake/import/platform_import_file_picker.dart';
import '../infrastructure/intake/import/repository/drift_import_batch_repository.dart';
import '../infrastructure/intake/import/repository/drift_import_mapping_repository.dart';
import '../infrastructure/intake/import/wechat/wechat_file_reader.dart';
import '../infrastructure/intake/import/yimu/yimu_file_reader.dart';
import '../infrastructure/ledger/repository/drift_account_query_repository.dart';
import '../infrastructure/ledger/repository/drift_account_reconciliation_repository.dart';
import '../infrastructure/ledger/repository/drift_account_repository.dart';
import '../infrastructure/ledger/repository/drift_budget_query_source.dart';
import '../infrastructure/ledger/repository/drift_budget_repository.dart';
import '../infrastructure/ledger/repository/drift_ledger_metrics_source.dart';
import '../infrastructure/ledger/repository/drift_entry_read_repository.dart';
import '../infrastructure/credit/repository/drift_credit_account_repository.dart';
import '../infrastructure/credit/repository/drift_bill_repository.dart';
import '../infrastructure/credit/repository/drift_bill_generation_suppression_repository.dart';
import '../infrastructure/credit/repository/drift_credit_bill_source_repository.dart';
import '../infrastructure/credit/repository/drift_installment_repository.dart';
import '../infrastructure/credit/repository/drift_installment_product_repository.dart';
import '../domain/credit/port/installment_product_repository.dart';
import '../application/credit/product/installment_product_app_service.dart';
import '../infrastructure/credit/repository/drift_repayment_repository.dart';
import '../infrastructure/credit/query/drift_installment_progress_source.dart';
import '../infrastructure/credit/installment_statistics_change_source.dart';
import '../infrastructure/credit/business_activity/drift_credit_business_activity_source.dart';
import '../infrastructure/credit/adapter/ledger_credit_ledger_port.dart';
import '../infrastructure/credit/adapter/ledger_credit_account_port.dart';
import '../infrastructure/ledger/repository/drift_posting_repository.dart';
import '../infrastructure/ledger/repository/drift_system_account_resolver.dart';
import '../infrastructure/ledger/repository/drift_transaction_line_read_repository.dart';
import '../infrastructure/ledger/repository/drift_transaction_read_repository.dart';
import '../infrastructure/ledger/repository/drift_transaction_tag_repository.dart';
import '../infrastructure/ledger/repository/drift_counterparty_repository.dart';
import '../infrastructure/orchestration/advance_ledger_port.dart';
import '../infrastructure/orchestration/amortization_ledger_port.dart';
import '../infrastructure/orchestration/advance/business_activity/drift_advance_business_activity_source.dart';
import '../infrastructure/orchestration/amortization/business_activity/drift_amortization_business_activity_source.dart';
import '../infrastructure/orchestration/repository/drift_advance_case_repository.dart';
import '../infrastructure/orchestration/repository/drift_amortization_repository.dart';
import '../infrastructure/transaction_view/business_activity/drift_ledger_business_activity_source.dart';
import '../infrastructure/transaction_view/business_activity/drift_business_activity_change_source.dart';
import '../application/ledger/counterparty/port/counterparty_repository.dart';
import '../application/ledger/tag/port/tag_repository.dart';
import '../infrastructure/database/drift_app_settings_store.dart';
import '../infrastructure/database/drift_asset_section_collapse_store.dart';
import '../infrastructure/database/drift_log_retention_store.dart';
import '../infrastructure/database/drift_transaction_runner.dart';
import '../infrastructure/database/drift_update_channel_store.dart';
import '../infrastructure/shared/uuid_id_generator.dart';
import '../application/ledger/ledger_command_api.dart';
import '../application/ledger/ledger_query_api.dart';
import '../application/ledger/ledger_query_port_api.dart';
import '../application/ledger/reconciliation/port/account_reconciliation_repository.dart';
import '../application/transaction_view/transaction_view_query_api.dart';
import '../application/transaction_view/business_activity/source/advance_business_activity_source.dart';
import '../application/transaction_view/business_activity/source/amortization_business_activity_source.dart';
import '../application/transaction_view/business_activity/source/credit_business_activity_source.dart';
import '../application/transaction_view/business_activity_item/source/advance_business_activity_item_source.dart';
import '../application/transaction_view/business_activity_item/source/amortization_business_activity_item_source.dart';
import '../application/transaction_view/business_activity_item/source/installment_business_activity_item_source.dart';
import '../application/transaction_view/business_activity_item/source/repayment_business_activity_item_source.dart';
import '../application/orchestration/advance/command/advance_orchestration_app_service.dart';
import '../application/orchestration/advance/query/advance_case_query_service.dart';
import '../application/orchestration/advance/query/advance_business_activity_query_service.dart';
import '../application/orchestration/amortization/command/amortization_plan_app_service.dart';
import '../application/orchestration/amortization/query/amortization_plan_query_service.dart';
import '../application/orchestration/amortization/query/amortization_business_activity_item_query.dart';
import '../application/orchestration/amortization/query/amortization_business_activity_query_service.dart';
import '../application/orchestration/task/amortization_generation_task.dart';
import '../application/intake/import/command/import_plan_app_service.dart';
import '../application/intake/import/command/import_parser_registry.dart';
import '../application/intake/import/command/port/import_file_picker.dart';
import '../application/intake/import/command/import_workflow_app_service.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import '../application/shared/task/pull_task_scheduler.dart';
import '../application/credit/installment/port/installment_plan_change_port.dart';
import '../application/credit/installment/query/port/installment_statistics_change_source.dart';
import '../application/credit/repayment/query/repayment_owner_query.dart';
import '../application/credit/task/installment_repricing_task.dart';
import '../infrastructure/credit/adapter/installment_plan_change_adapter.dart';
import '../domain/ledger/port/account_repository.dart';
import '../domain/ledger/port/budget_repository.dart';
import '../domain/intake/import/port/import_batch_repository.dart';
import '../domain/intake/import/port/import_ledger_port.dart';
import '../domain/intake/import/port/import_mapping_repository.dart';
import '../domain/intake/import/port/import_file_reader.dart';
import '../domain/intake/import/source/alipay/alipay_import_parser.dart';
import '../domain/intake/import/source/jd/jd_import_parser.dart';
import '../domain/intake/rules/recognition_rule_catalog.dart';
import '../domain/intake/import/source/wechat/wechat_import_parser.dart';
import '../domain/intake/import/source/yimu/yimu_import_parser.dart';
import '../domain/credit/port/bill_repository.dart';
import '../domain/credit/port/bill_generation_suppression_repository.dart';
import '../domain/credit/port/credit_account_repository.dart';
import '../domain/credit/port/credit_bill_source_repository.dart';
import '../domain/credit/port/installment_repository.dart';
import '../domain/credit/port/installment_refund_reduction_repository.dart';
import '../domain/credit/port/repayment_repository.dart';
import '../domain/credit/port/credit_ledger_port.dart';
import '../domain/ledger/port/system_account_resolver.dart';
import '../domain/orchestration/port/advance_case_repository.dart';
import '../domain/orchestration/port/advance_ledger_port.dart';
import '../domain/orchestration/port/amortization_ledger_port.dart';
import '../domain/orchestration/port/amortization_repository.dart';
import '../domain/ledger/service/account/account_role_policy.dart';
import '../domain/ledger/service/posting/account_posting_service.dart';
import '../domain/ledger/service/posting/ledger_posting_service.dart';
import '../domain/ledger/service/posting/posting_engine.dart';
import '../application/shared/app_settings_store.dart';
import '../application/shared/asset_section_collapse_store.dart';
import '../application/shared/log_retention_store.dart';
import '../application/shared/transaction_runner.dart';
import '../application/shared/update_channel_store.dart';
import '../application/shared/app_data_refresh.dart';
import '../application/data_management/backup/backup_service.dart';
import '../application/data_management/backup/command/automatic_backup_service.dart';
import '../application/data_management/backup/port/automatic_backup_state_store.dart';
import '../application/data_management/backup/port/automatic_backup_storage.dart';
import '../application/data_management/task/automatic_backup_task.dart';
import '../application/data_management/icons/port/user_business_icon_store.dart';
import '../infrastructure/data_management/icons/platform_user_business_icon_store.dart';
import '../infrastructure/data_management/backup/drift_backup_gateway.dart';
import '../application/data_management/backup/backup_archive.dart';
import '../infrastructure/data_management/backup/platform_backup_archive.dart';
import '../infrastructure/data_management/backup/drift_automatic_backup_state_store.dart';
import '../infrastructure/data_management/backup/platform_automatic_backup_storage.dart';
import '../core/id/id_generator.dart';
import '../application/insurance/attachment/port/insurance_attachment_storage.dart';
import '../application/insurance/commercial_insurance/command/commercial_insurance_app_service.dart';
import '../application/insurance/coverage_overview/query/insurance_coverage_query_service.dart';
import '../application/insurance/insured_person/command/insured_person_app_service.dart';
import '../application/insurance/social_insurance/command/social_insurance_app_service.dart';
import '../domain/insurance/port/commercial_insurance_repository.dart';
import '../domain/insurance/port/insured_person_repository.dart';
import '../domain/insurance/port/social_insurance_repository.dart';
import '../infrastructure/insurance/platform_insurance_attachment_storage.dart';
import '../infrastructure/insurance/repository/drift_commercial_insurance_repository.dart';
import '../infrastructure/insurance/repository/drift_insured_person_repository.dart';
import '../infrastructure/insurance/repository/drift_social_insurance_repository.dart';

import 'recognition_rules_provider.dart';

part 'provider.g.dart';

/// 由 main() 用 bootstrap 创建的实例 override。
@Riverpod(keepAlive: true)
AppLogFileSink appLogFileSink(Ref ref) {
  throw UnimplementedError('appLogFileSink 必须在 ProviderScope 中 override。');
}

@Riverpod(keepAlive: true)
AppLogReader appLogReader(Ref ref) {
  return AppLogReader(directory: ref.watch(appLogFileSinkProvider).directory);
}

@Riverpod(keepAlive: true)
RecognitionRuleCatalog builtinRecognitionRuleCatalog(Ref ref) {
  throw UnimplementedError(
    'builtinRecognitionRuleCatalog 必须在 ProviderScope 中 override。',
  );
}

@Riverpod(keepAlive: true)
ImportFilePicker importFilePicker(Ref ref) {
  return const PlatformImportFilePicker();
}

@Riverpod(keepAlive: true)
ImportFileReader yimuFileReader(Ref ref) {
  return YimuFileReader();
}

@Riverpod(keepAlive: true)
ImportFileReader alipayFileReader(Ref ref) {
  return const AlipayFileReader();
}

@Riverpod(keepAlive: true)
ImportFileReader wechatFileReader(Ref ref) {
  return const WechatFileReader();
}

@Riverpod(keepAlive: true)
ImportFileReader jdFileReader(Ref ref) {
  return const JdFileReader();
}

@Riverpod(keepAlive: true)
YimuImportParser yimuImportParser(Ref ref) {
  return YimuImportParser(
    bookingRates: BookingRates.baseOnly(ref.watch(ledgerBaseCurrencyProvider)),
    reader: ref.watch(yimuFileReaderProvider),
  );
}

@Riverpod(keepAlive: true)
AlipayImportParser alipayImportParser(Ref ref) {
  return AlipayImportParser(
    bookingRates: BookingRates.baseOnly(ref.watch(ledgerBaseCurrencyProvider)),
    reader: ref.watch(alipayFileReaderProvider),
  );
}

@Riverpod(keepAlive: true)
WechatImportParser wechatImportParser(Ref ref) {
  return WechatImportParser(
    bookingRates: BookingRates.baseOnly(ref.watch(ledgerBaseCurrencyProvider)),
    reader: ref.watch(wechatFileReaderProvider),
  );
}

@Riverpod(keepAlive: true)
JdImportParser jdImportParser(Ref ref) {
  return JdImportParser(
    bookingRates: BookingRates.baseOnly(ref.watch(ledgerBaseCurrencyProvider)),
    reader: ref.watch(jdFileReaderProvider),
  );
}

@Riverpod(keepAlive: true)
ImportPlanAppService importPlanAppService(Ref ref) {
  final parsers = ImportParserRegistry([
    ref.watch(yimuImportParserProvider),
    ref.watch(alipayImportParserProvider),
    ref.watch(wechatImportParserProvider),
    ref.watch(jdImportParserProvider),
  ]);
  return ImportPlanAppServiceImpl(parsers: parsers);
}

@Riverpod(keepAlive: true)
ImportMappingRepository importMappingRepository(Ref ref) {
  return DriftImportMappingRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
ImportBatchRepository importBatchRepository(Ref ref) {
  return DriftImportBatchRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
ImportLedgerPort importLedgerPort(Ref ref) {
  return LedgerImportPort(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    posting: ref.watch(transactionPostingAppServiceProvider),
    editing: ref.watch(transactionEditAppServiceProvider),
    transactions: ref.watch(transactionQueryServiceProvider),
    accounts: ref.watch(accountQueryServiceProvider),
    accountCommands: ref.watch(accountAppServiceProvider),
    categoryCommands: ref.watch(categoryAppServiceProvider),
    systemAccounts: ref.watch(systemAccountResolverProvider),
    creditAccounts: ref.watch(creditAccountAppServiceProvider),
    advances: ref.watch(advanceOrchestrationAppServiceProvider),
  );
}

@Riverpod(keepAlive: true)
ImportWorkflowAppService importWorkflowAppService(Ref ref) {
  return ImportWorkflowAppServiceImpl(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    loadRules: ref.watch(recognitionRulesAppServiceProvider).loadCatalog,
    mappings: ref.watch(importMappingRepositoryProvider),
    batches: ref.watch(importBatchRepositoryProvider),
    ledger: ref.watch(importLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
IdGenerator idGenerator(Ref ref) {
  return const UuidIdGenerator();
}

@Riverpod(keepAlive: true)
InsuredPersonRepository insuredPersonRepository(Ref ref) {
  return DriftInsuredPersonRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
CommercialInsuranceRepository commercialInsuranceRepository(Ref ref) {
  return DriftCommercialInsuranceRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
SocialInsuranceRepository socialInsuranceRepository(Ref ref) {
  return DriftSocialInsuranceRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
InsuranceAttachmentStorage insuranceAttachmentStorage(Ref ref) {
  return PlatformInsuranceAttachmentStorage(
    ids: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
InsuredPersonAppService insuredPersonAppService(Ref ref) {
  return InsuredPersonAppServiceImpl(
    insuredPeople: ref.watch(insuredPersonRepositoryProvider),
    commercialInsurances: ref.watch(commercialInsuranceRepositoryProvider),
    socialInsurances: ref.watch(socialInsuranceRepositoryProvider),
    runner: ref.watch(transactionRunnerProvider),
    ids: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
CommercialInsuranceAppService commercialInsuranceAppService(Ref ref) {
  return CommercialInsuranceAppServiceImpl(
    insurances: ref.watch(commercialInsuranceRepositoryProvider),
    insuredPeople: ref.watch(insuredPersonRepositoryProvider),
    attachmentStorage: ref.watch(insuranceAttachmentStorageProvider),
    runner: ref.watch(transactionRunnerProvider),
    ids: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
SocialInsuranceAppService socialInsuranceAppService(Ref ref) {
  return SocialInsuranceAppServiceImpl(
    insurances: ref.watch(socialInsuranceRepositoryProvider),
    insuredPeople: ref.watch(insuredPersonRepositoryProvider),
    runner: ref.watch(transactionRunnerProvider),
    ids: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
InsuranceCoverageQueryService insuranceCoverageQueryService(Ref ref) {
  return InsuranceCoverageQueryServiceImpl(
    insuredPeople: ref.watch(insuredPersonRepositoryProvider),
    commercialInsurances: ref.watch(commercialInsuranceRepositoryProvider),
    socialInsurances: ref.watch(socialInsuranceRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
SystemAccountResolver systemAccountResolver(Ref ref) {
  return DriftSystemAccountResolver(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AccountRepository accountRepository(Ref ref) {
  return DriftAccountRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
BudgetRepository budgetRepository(Ref ref) {
  return DriftBudgetRepository(
    ref.watch(appDatabaseProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  );
}

@Riverpod(keepAlive: true)
BudgetQuerySource budgetQuerySource(Ref ref) {
  return DriftBudgetQuerySource(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
BudgetAppService budgetAppService(Ref ref) {
  return BudgetAppServiceImpl(
    budgets: ref.watch(budgetRepositoryProvider),
    accounts: ref.watch(accountRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
BudgetQueryService budgetQueryService(Ref ref) {
  return BudgetQueryServiceImpl(
    ref.watch(budgetQuerySourceProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  );
}

@Riverpod(keepAlive: true)
AccountQueryRepository accountQueryRepository(Ref ref) {
  return DriftAccountQueryRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AccountQueryService accountQueryService(Ref ref) {
  return AccountQueryServiceImpl(
    accounts: ref.watch(accountQueryRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
DriftPostingRepository ledgerRepository(Ref ref) {
  return DriftPostingRepository(
    ref.watch(appDatabaseProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionReadRepository transactionReadRepository(Ref ref) {
  return DriftTransactionReadRepository(
    ref.watch(appDatabaseProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionTagRepository transactionTagRepository(Ref ref) {
  return DriftTransactionTagRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
CounterpartyRepository counterpartyRepository(Ref ref) {
  return DriftCounterpartyRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
TagApplicationService tagApplicationService(Ref ref) {
  return TagApplicationService(
    repository: ref.watch(transactionTagRepositoryProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
CounterpartyApplicationService counterpartyApplicationService(Ref ref) {
  return CounterpartyApplicationService(
    repository: ref.watch(counterpartyRepositoryProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
EntryReadRepository entryReadRepository(Ref ref) {
  return DriftEntryReadRepository(
    ref.watch(appDatabaseProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionLineReadRepository transactionLineReadRepository(Ref ref) {
  return DriftTransactionLineReadRepository(
    ref.watch(appDatabaseProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  );
}

@Riverpod(keepAlive: true)
LedgerMetricsSource ledgerMetricsSource(Ref ref) {
  return DriftLedgerMetricsSource(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
TransactionRunner transactionRunner(Ref ref) {
  return DriftTransactionRunner(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
UpdateChannelStore updateChannelStore(Ref ref) {
  return DriftUpdateChannelStore(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AppSettingsStore appSettingsStore(Ref ref) {
  return DriftAppSettingsStore(ref.watch(appDatabaseProvider));
}

final backupServiceProvider = Provider<BackupService>((ref) {
  return BackupService(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    gateway: DriftBackupGateway(
      ref.watch(appDatabaseProvider),
      baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    ),
    transactionRunner: ref.watch(transactionRunnerProvider),
    assets: ref.watch(userBusinessIconStoreProvider),
    appVersion: '0.7.0-dev.2+58',
  );
});

final userBusinessIconStoreProvider = Provider<UserBusinessIconStore>((ref) {
  return PlatformUserBusinessIconStore(
    ids: const UuidIdGenerator(),
    database: ref.watch(appDatabaseProvider),
  );
});

final backupArchivePortProvider = Provider<BackupArchivePort>((ref) {
  return const PlatformBackupArchive();
});

final automaticBackupCoordinatorProvider = Provider<AutomaticBackupCoordinator>(
  (ref) => AutomaticBackupCoordinator(),
);

final automaticBackupStateStoreProvider = Provider<AutomaticBackupStateStore>(
  (ref) => DriftAutomaticBackupStateStore(ref.watch(appDatabaseProvider)),
);

final automaticBackupStorageProvider = Provider<AutomaticBackupStorage>(
  (ref) => PlatformAutomaticBackupStorage(),
);

final automaticBackupServiceProvider = Provider<AutomaticBackupService>((ref) {
  final service = AutomaticBackupService(
    backup: ref.watch(backupServiceProvider),
    stateStore: ref.watch(automaticBackupStateStoreProvider),
    storage: ref.watch(automaticBackupStorageProvider),
    coordinator: ref.watch(automaticBackupCoordinatorProvider),
  );
  ref.onDispose(service.close);
  return service;
});

final appDataRefreshProvider = Provider<AppDataRefresh>((ref) {
  return _AppDataRefresh(() => ref.invalidate(appDatabaseProvider));
});

class _AppDataRefresh implements AppDataRefresh {
  const _AppDataRefresh(this._refresh);

  final void Function() _refresh;

  @override
  void refresh() => _refresh();
}

@Riverpod(keepAlive: true)
AssetSectionCollapseStore assetSectionCollapseStore(Ref ref) {
  return DriftAssetSectionCollapseStore(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
LogRetentionStore logRetentionStore(Ref ref) {
  return DriftLogRetentionStore(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AccountAppService accountAppService(Ref ref) {
  return _buildAccountAppService(ref);
}

AccountAppServiceImpl _buildAccountAppService(Ref ref) {
  return AccountAppServiceImpl(
    ref.watch(accountRepositoryProvider),
    bookRepository: ref.watch(bookRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    ledgerPostingService: ref.watch(ledgerPostingServiceProvider),
    transactionRepository: ref.watch(ledgerRepositoryProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    reconciliationSnapshots: ref.watch(accountReconciliationRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
AccountReconciliationRepository accountReconciliationRepository(Ref ref) {
  return DriftAccountReconciliationRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AccountReconciliationQueryService accountReconciliationQueryService(Ref ref) {
  return AccountReconciliationQueryServiceImpl(
    ref.watch(accountReconciliationRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
AccountReconciliationAppService accountReconciliationAppService(Ref ref) {
  return AccountReconciliationAppServiceImpl(
    accounts: ref.watch(accountRepositoryProvider),
    snapshots: ref.watch(accountReconciliationRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
CategoryAppService categoryAppService(Ref ref) {
  return CategoryAppServiceImpl(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    repository: ref.watch(accountRepositoryProvider),
    transactionRepository: ref.watch(ledgerRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
CategoryQueryService categoryQueryService(Ref ref) {
  return CategoryQueryServiceImpl(
    accounts: ref.watch(accountQueryServiceProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionLedgerWriter transactionLedgerWriter(Ref ref) {
  return TransactionLedgerWriter(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    bookRepository: ref.watch(bookRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    transactionRepository: ref.watch(ledgerRepositoryProvider),
    transactionGroupRepository: ref.watch(ledgerRepositoryProvider),
    accountRepository: ref.watch(accountRepositoryProvider),
    transactionTagRepository: ref.watch(transactionTagRepositoryProvider),
    counterpartyRepository: ref.watch(counterpartyRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
AdvanceCaseRepository advanceCaseRepository(Ref ref) {
  return DriftAdvanceCaseRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AmortizationRepository amortizationRepository(Ref ref) {
  return DriftAmortizationRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
AdvanceLedgerPort advanceLedgerPort(Ref ref) {
  return LedgerAdvancePort(
    posting: ref.watch(transactionPostingAppServiceProvider),
    editing: ref.watch(transactionEditAppServiceProvider),
    groups: ref.watch(ledgerRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
AmortizationLedgerPort amortizationLedgerPort(Ref ref) {
  return LedgerAmortizationPort(
    transactions: ref.watch(ledgerRepositoryProvider),
    posting: ref.watch(transactionPostingAppServiceProvider),
    editing: ref.watch(transactionEditAppServiceProvider),
    accounts: ref.watch(accountRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
AdvanceOrchestrationAppService advanceOrchestrationAppService(Ref ref) {
  return AdvanceOrchestrationAppServiceImpl(
    cases: ref.watch(advanceCaseRepositoryProvider),
    ledger: ref.watch(advanceLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
AmortizationPlanAppService amortizationPlanAppService(Ref ref) {
  return AmortizationPlanAppServiceImpl(
    repository: ref.watch(amortizationRepositoryProvider),
    ledger: ref.watch(amortizationLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
AmortizationPlanQueryService amortizationPlanQueryService(Ref ref) {
  return AmortizationPlanQueryService(
    ref.watch(amortizationRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
AmortizationBusinessActivityItemQueryService
amortizationBusinessActivityItemQueryService(Ref ref) {
  return AmortizationBusinessActivityItemQueryService(
    ref.watch(amortizationPlanQueryServiceProvider),
  );
}

@Riverpod(keepAlive: true)
AdvanceCaseQueryService advanceCaseQueryService(Ref ref) {
  return AdvanceCaseQueryService(
    repository: ref.watch(advanceCaseRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
LedgerPostingService ledgerPostingService(Ref ref) {
  return LedgerPostingService(
    accountRepository: ref.watch(accountRepositoryProvider),
    systemAccountResolver: ref.watch(systemAccountResolverProvider),
    postingEngine: PostingEngine(idGenerator: ref.watch(idGeneratorProvider)),
    accountPostingService: const DefaultAccountPostingService(),
    accountRolePolicy: AccountRolePolicy(
      accountRepository: ref.watch(accountRepositoryProvider),
    ),
  );
}

@Riverpod(keepAlive: true)
TransactionPostingAppService transactionPostingAppService(Ref ref) {
  return TransactionPostingAppServiceImpl(
    accountRepository: ref.watch(accountRepositoryProvider),
    transactionGroupRepository: ref.watch(ledgerRepositoryProvider),
    systemAccountResolver: ref.watch(systemAccountResolverProvider),
    ledgerWriter: ref.watch(transactionLedgerWriterProvider),
    idGenerator: ref.watch(idGeneratorProvider),
    ledgerPostingService: ref.watch(ledgerPostingServiceProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionEditAppService transactionEditAppService(Ref ref) {
  return TransactionEditAppServiceImpl(
    accountRepository: ref.watch(accountRepositoryProvider),
    transactionGroupRepository: ref.watch(ledgerRepositoryProvider),
    systemAccountResolver: ref.watch(systemAccountResolverProvider),
    ledgerWriter: ref.watch(transactionLedgerWriterProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionUpdateAppService transactionUpdateAppService(Ref ref) {
  return TransactionUpdateAppServiceImpl(
    transactionRepository: ref.watch(ledgerRepositoryProvider),
    transactionGroupRepository: ref.watch(ledgerRepositoryProvider),
    ledgerWriter: ref.watch(transactionLedgerWriterProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionCleanupAppService transactionCleanupAppService(Ref ref) {
  return TransactionCleanupAppServiceImpl(
    transactionRunner: ref.watch(transactionRunnerProvider),
    transactionReadRepository: ref.watch(transactionReadRepositoryProvider),
    editService: ref.watch(transactionEditAppServiceProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionBatchOperationAppService transactionBatchOperationAppService(
  Ref ref,
) {
  return TransactionBatchOperationAppServiceImpl(
    transactionRunner: ref.watch(transactionRunnerProvider),
    transactionReadRepository: ref.watch(transactionReadRepositoryProvider),
    transactionEditService: ref.watch(transactionEditAppServiceProvider),
    transactionTagRepository: ref.watch(transactionTagRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
CategoryTransactionMigrationAppService categoryTransactionMigrationAppService(
  Ref ref,
) {
  return CategoryTransactionMigrationAppServiceImpl(
    accountRepository: ref.watch(accountRepositoryProvider),
    transactionReadRepository: ref.watch(transactionReadRepositoryProvider),
    editService: ref.watch(transactionEditAppServiceProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionQueryService transactionQueryService(Ref ref) {
  return TransactionQueryServiceImpl(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    transactionRead: ref.watch(transactionReadRepositoryProvider),
    entryRead: ref.watch(entryReadRepositoryProvider),
    lineRead: ref.watch(transactionLineReadRepositoryProvider),
    accountQuery: ref.watch(accountQueryServiceProvider),
    counterpartyRepository: ref.watch(counterpartyRepositoryProvider),
    metricsSource: ref.watch(ledgerMetricsSourceProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionFeedQueryService transactionFeedQueryService(Ref ref) {
  return TransactionFeedQueryServiceImpl(
    transactions: ref.watch(transactionQueryServiceProvider),
    businessItems: ref.watch(businessActivityItemQueryProvider),
  );
}

@Riverpod(keepAlive: true)
BusinessActivityQueryService businessActivityQueryService(Ref ref) {
  final database = ref.watch(appDatabaseProvider);
  return BusinessActivityQueryServiceImpl(
    sources: [
      DriftLedgerBusinessActivitySource(database),
      AdvanceBusinessActivitySource(
        ref.watch(advanceBusinessActivityQueryServiceProvider),
        ref.watch(advanceCaseQueryServiceProvider),
        ref.watch(transactionQueryServiceProvider),
      ),
      AmortizationBusinessActivitySource(
        ref.watch(amortizationBusinessActivityQueryServiceProvider),
        ref.watch(amortizationPlanQueryServiceProvider),
      ),
      CreditBusinessActivitySource(
        ref.watch(creditBusinessActivityQueryServiceProvider),
        ref.watch(installmentQueryServiceProvider),
      ),
    ],
    transactionQuery: ref.watch(transactionQueryServiceProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    changes: DriftBusinessActivityChangeSource(database),
  );
}

@Riverpod(keepAlive: true)
AdvanceBusinessActivityQueryService advanceBusinessActivityQueryService(
  Ref ref,
) {
  return AdvanceBusinessActivityQueryServiceImpl(
    DriftAdvanceBusinessActivitySource(ref.watch(appDatabaseProvider)),
  );
}

@Riverpod(keepAlive: true)
AmortizationBusinessActivityQueryService
amortizationBusinessActivityQueryService(Ref ref) {
  return AmortizationBusinessActivityQueryServiceImpl(
    DriftAmortizationBusinessActivitySource(ref.watch(appDatabaseProvider)),
  );
}

@Riverpod(keepAlive: true)
CreditBusinessActivityQueryService creditBusinessActivityQueryService(Ref ref) {
  return CreditBusinessActivityQueryServiceImpl(
    source: DriftCreditBusinessActivitySource(ref.watch(appDatabaseProvider)),
    changes: ref.watch(installmentStatisticsChangeSourceProvider),
  );
}

@Riverpod(keepAlive: true)
BusinessActivityItemQuery businessActivityItemQuery(Ref ref) {
  return BusinessActivityItemQueryImpl(
    sources: [
      AdvanceBusinessActivityItemSource(
        ref.watch(advanceCaseQueryServiceProvider),
      ),
      InstallmentBusinessActivityItemSource(
        ref.watch(installmentQueryServiceProvider),
      ),
      RepaymentBusinessActivityItemSource(
        ref.watch(creditBusinessActivityQueryServiceProvider),
      ),
      AmortizationBusinessActivityItemSource(
        ref.watch(amortizationBusinessActivityItemQueryServiceProvider),
      ),
    ],
  );
}

@Riverpod(keepAlive: true)
TransactionDetailContextQuery transactionDetailContextQuery(Ref ref) {
  return TransactionDetailContextQueryImpl(
    transactions: ref.watch(transactionQueryServiceProvider),
    businessItems: ref.watch(businessActivityItemQueryProvider),
    amortizationPlans: ref.watch(amortizationPlanQueryServiceProvider),
  );
}

@Riverpod(keepAlive: true)
TransactionDetailQuery transactionDetailQuery(Ref ref) {
  return TransactionDetailQueryImpl(
    localContext: ref.watch(transactionDetailContextQueryProvider),
    businessActivities: ref.watch(businessActivityQueryServiceProvider),
  );
}

@Riverpod(keepAlive: true)
FinancialMetricsService financialMetricsService(Ref ref) {
  return FinancialMetricsServiceImpl(
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
    metricsSource: ref.watch(ledgerMetricsSourceProvider),
    accountQuery: ref.watch(accountQueryServiceProvider),
    tagRepository: ref.watch(transactionTagRepositoryProvider),
  );
}

final _assetViewStorageProvider = Provider<DriftAssetViewRepository>(
  (ref) => DriftAssetViewRepository(ref.watch(appDatabaseProvider)),
);

@Riverpod(keepAlive: true)
AssetViewAppService assetViewAppService(Ref ref) => AssetViewAppServiceImpl(
  views: ref.watch(_assetViewStorageProvider),
  references: LedgerAssetViewReferences(
    accounts: ref.watch(accountQueryServiceProvider),
  ),
  transactionRunner: ref.watch(transactionRunnerProvider),
  ids: ref.watch(idGeneratorProvider),
);

@Riverpod(keepAlive: true)
AssetViewAccountAppService assetViewAccountAppService(Ref ref) =>
    AssetViewAccountAppServiceImpl(
      views: ref.watch(_assetViewStorageProvider),
      accounts: FinancialAssetViewAccounts(
        ledger: ref.watch(accountAppServiceProvider),
        credit: ref.watch(creditAccountAppServiceProvider),
      ),
      transactionRunner: ref.watch(transactionRunnerProvider),
    );

@Riverpod(keepAlive: true)
AssetViewQueryService assetViewQueryService(Ref ref) =>
    AssetViewQueryServiceImpl(
      baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
      views: ref.watch(_assetViewStorageProvider),
      metrics: LedgerAssetViewMetricsSource(
        ref.watch(accountQueryServiceProvider),
        ref.watch(exchangeRateAppServiceProvider),
      ),
    );

@Riverpod(keepAlive: true)
AssetViewPreferencesStore assetViewPreferencesStore(Ref ref) =>
    DriftAssetViewPreferencesStore(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
CreditAccountRepository creditAccountRepository(Ref ref) {
  return DriftCreditAccountRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
BillRepository billRepository(Ref ref) {
  return DriftBillRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
BillGenerationSuppressionRepository billGenerationSuppressionRepository(
  Ref ref,
) {
  return DriftBillGenerationSuppressionRepository(
    ref.watch(appDatabaseProvider),
  );
}

@Riverpod(keepAlive: true)
CreditBillSourceRepository creditBillSourceRepository(Ref ref) {
  return DriftCreditBillSourceRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
CreditAccountAppService creditAccountAppService(Ref ref) {
  return CreditAccountAppServiceImpl(
    ledger: ref.watch(creditAccountLedgerPortProvider),
    ledgerForCurrency: ref.watch(creditLedgerPortProvider),
    creditAccounts: ref.watch(creditAccountRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    installments: ref.watch(installmentRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    suppressions: ref.watch(billGenerationSuppressionRepositoryProvider),
    billSources: ref.watch(creditBillSourceRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
CreditAccountQueryService creditAccountQueryService(Ref ref) {
  return CreditAccountQueryServiceImpl(
    creditAccounts: ref.watch(creditAccountRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    installments: ref.watch(installmentRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentRepository installmentRepository(Ref ref) {
  return DriftInstallmentRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
InstallmentRefundReductionRepository installmentRefundReductionRepository(
  Ref ref,
) {
  return DriftInstallmentRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
InstallmentProductRepository installmentProductRepository(Ref ref) =>
    DriftInstallmentProductRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
InstallmentProductAppService installmentProductAppService(Ref ref) =>
    InstallmentProductAppServiceImpl(
      repository: ref.watch(installmentProductRepositoryProvider),
      runner: ref.watch(transactionRunnerProvider),
      ids: ref.watch(idGeneratorProvider),
    );

@Riverpod(keepAlive: true)
RepaymentRepository repaymentRepository(Ref ref) {
  return DriftRepaymentRepository(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
RepaymentOwnerQuery repaymentOwnerQuery(Ref ref) {
  return RepaymentOwnerQueryImpl(
    repository: ref.watch(repaymentRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
CreditAccountLedgerPort creditAccountLedgerPort(Ref ref) {
  return LedgerCreditAccountPort(
    ref.watch(accountAppServiceProvider),
    accountDeletion: _buildAccountAppService(ref),
  );
}

@Riverpod(keepAlive: true)
CreditLedgerPort creditLedgerPort(Ref ref) {
  return LedgerCreditLedgerPort(
    accountQueryService: ref.watch(accountQueryServiceProvider),
    postingService: ref.watch(transactionPostingAppServiceProvider),
    editService: ref.watch(transactionEditAppServiceProvider),
    updateService: ref.watch(transactionUpdateAppServiceProvider),
    transactionQueryService: ref.watch(transactionQueryServiceProvider),
  );
}

@Riverpod(keepAlive: true)
BillRepaymentAppService billRepaymentAppService(Ref ref) {
  return BillRepaymentAppServiceImpl(
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    installments: ref.watch(installmentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentPrepaymentAppService installmentPrepaymentAppService(Ref ref) {
  return InstallmentPrepaymentAppServiceImpl(
    plans: ref.watch(installmentPlanChangePortProvider),
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    installments: ref.watch(installmentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
AccountRepaymentAppService accountRepaymentAppService(Ref ref) {
  return AccountRepaymentAppServiceImpl(
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    installments: ref.watch(installmentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentContractAppService installmentContractAppService(Ref ref) {
  return InstallmentContractAppServiceImpl(
    repository: ref.watch(installmentRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
DisbursementInstallmentAppService disbursementInstallmentAppService(Ref ref) {
  return DisbursementInstallmentAppServiceImpl(
    installments: ref.watch(installmentRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    runner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
ConsumptionInstallmentAppService consumptionInstallmentAppService(Ref ref) {
  return ConsumptionInstallmentAppServiceImpl(
    installments: ref.watch(installmentRepositoryProvider),
    creditAccounts: ref.watch(creditAccountRepositoryProvider),
    refundReductions: ref.watch(installmentRefundReductionRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    plans: ref.watch(installmentPlanAppServiceProvider),
    runner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentContractEditAppService installmentContractEditAppService(Ref ref) {
  return InstallmentContractEditAppServiceImpl(
    contracts: ref.watch(installmentContractAppServiceProvider),
    plans: ref.watch(installmentPlanAppServiceProvider),
    runner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentStatusRepairAppService installmentStatusRepairAppService(Ref ref) {
  return InstallmentStatusRepairAppService(
    installments: ref.watch(installmentRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentQueryService installmentQueryService(Ref ref) {
  return InstallmentQueryServiceImpl(
    repository: ref.watch(installmentRepositoryProvider),
    progress: DriftInstallmentProgressSource(ref.watch(appDatabaseProvider)),
    changes: ref.watch(installmentStatisticsChangeSourceProvider),
    ledger: ref.watch(creditLedgerPortProvider),
  );
}

@Riverpod(keepAlive: true)
InstallmentStatisticsChangeSource installmentStatisticsChangeSource(Ref ref) {
  return DriftInstallmentStatisticsChangeSource(ref.watch(appDatabaseProvider));
}

@Riverpod(keepAlive: true)
InstallmentStatisticsQuery installmentStatisticsQuery(Ref ref) {
  return InstallmentStatisticsQueryImpl(
    installments: ref.watch(installmentRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    changes: ref.watch(installmentStatisticsChangeSourceProvider),
  );
}

@Riverpod(keepAlive: true)
ContractMetricsQuery contractMetricsQuery(Ref ref) {
  return ContractMetricsQueryImpl(
    installments: ref.watch(installmentRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
ContractActivityQuery contractActivityQuery(Ref ref) {
  return ContractActivityQueryImpl(
    repayments: ref.watch(repaymentRepositoryProvider),
    refundReductions: ref.watch(installmentRefundReductionRepositoryProvider),
  );
}

@Riverpod(keepAlive: true)
LoanCalculatorQuery loanCalculatorQuery(Ref ref) {
  return const LoanCalculatorQueryImpl();
}

@Riverpod(keepAlive: true)
CreditBillGenerationAppService creditBillGenerationAppService(Ref ref) {
  return CreditBillGenerationAppServiceImpl(
    creditAccounts: ref.watch(creditAccountRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
    installments: ref.watch(installmentRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    bills: ref.watch(billRepositoryProvider),
    suppressions: ref.watch(billGenerationSuppressionRepositoryProvider),
    billSources: ref.watch(creditBillSourceRepositoryProvider),
    transactionRunner: ref.watch(transactionRunnerProvider),
    idGenerator: ref.watch(idGeneratorProvider),
  );
}

@Riverpod(keepAlive: true)
CreditBillGenerationTask creditBillGenerationTask(Ref ref) {
  return CreditBillGenerationTask(
    ref.watch(creditBillGenerationAppServiceProvider),
    onChanged: () {
      ref.invalidate(billQueryServiceProvider);
      ref.invalidate(creditAccountQueryServiceProvider);
    },
  );
}

@Riverpod(keepAlive: true)
AmortizationGenerationTask amortizationGenerationTask(Ref ref) {
  return AmortizationGenerationTask(
    ref.watch(amortizationPlanAppServiceProvider),
  );
}

@Riverpod(keepAlive: true)
PullTaskScheduler pullTaskScheduler(Ref ref) {
  final automaticBackup = ref.watch(automaticBackupServiceProvider);
  final scheduler = PullTaskScheduler(
    tasks: [
      DateBoundaryTask(
        onChanged: () => ref.invalidate(currentDateTimeProvider),
      ),
      ref.watch(amortizationGenerationTaskProvider),
      ref.watch(creditBillGenerationTaskProvider),
      InstallmentRepricingTask(
        ref.watch(installmentRepricingAppServiceProvider),
        onChanged: () {
          ref.invalidate(installmentQueryServiceProvider);
          ref.invalidate(contractMetricsQueryProvider);
          ref.invalidate(creditAccountQueryServiceProvider);
        },
      ),
      ref.watch(repaymentReminderTaskProvider),
      ref.watch(notificationVisibilityTaskProvider),
      ref.watch(referenceRatesTaskProvider),
      ref.watch(exchangeRatesTaskProvider),
      AutomaticBackupTask(automaticBackup),
    ],
  );
  var disposed = false;
  var revision = 0;
  Future<void> updateBackupSchedule() async {
    final currentRevision = ++revision;
    try {
      final next = await automaticBackup.nextCheckAt();
      if (!disposed && currentRevision == revision) {
        scheduler.updateTaskSchedule(AutomaticBackupTask.taskKey, next);
      }
    } on Exception catch (error, stackTrace) {
      Logger(
        'app.tasks',
      ).warning('Cannot update automatic backup schedule.', error, stackTrace);
    }
  }

  final backupChanges = automaticBackup.changes.listen(
    (_) => unawaited(updateBackupSchedule()),
  );
  unawaited(updateBackupSchedule());
  ref.onDispose(() {
    disposed = true;
    backupChanges.cancel();
  });
  ref.onDispose(scheduler.dispose);
  return scheduler;
}

@Riverpod(keepAlive: true)
ForegroundTaskRunner foregroundTaskRunner(Ref ref) {
  final scheduler = ref.watch(pullTaskSchedulerProvider);
  final inbox = ref.watch(notificationInboxServiceProvider);
  final runner = ForegroundTaskRunner(scheduler: scheduler);
  final inboxChanges = inbox.watch().listen(
    (messages) => scheduler.updateTaskSchedule(
      NotificationVisibilityTask.taskKey,
      NotificationInboxService.nextVisibleAtIn(messages, DateTime.now()),
    ),
    onError: (Object error, StackTrace stackTrace) {
      Logger('app.tasks').warning(
        'Cannot update notification visibility schedule.',
        error,
        stackTrace,
      );
    },
  );
  ref.onDispose(inboxChanges.cancel);
  ref.onDispose(runner.dispose);
  return runner;
}

@Riverpod(keepAlive: true)
RepaymentReminderAppService repaymentReminderAppService(Ref ref) {
  return RepaymentReminderAppService(
    settings: ref.watch(appSettingsStoreProvider),
    // This query is stateless. UI query invalidation must not recreate the
    // scheduler and discard the in-memory task execution watermarks.
    accounts: ref.read(creditAccountQueryServiceProvider),
    notifications: ref.watch(notificationSyncServiceProvider),
  );
}

@Riverpod(keepAlive: true)
RepaymentReminderTask repaymentReminderTask(Ref ref) {
  return RepaymentReminderTask(ref.watch(repaymentReminderAppServiceProvider));
}

@Riverpod(keepAlive: true)
InstallmentPlanAppService installmentPlanAppService(Ref ref) =>
    InstallmentPlanAppService(
      installments: ref.watch(installmentRepositoryProvider),
      repayments: ref.watch(repaymentRepositoryProvider),
      bills: ref.watch(billRepositoryProvider),
      refundReductions: ref.watch(installmentRefundReductionRepositoryProvider),
      runner: ref.watch(transactionRunnerProvider),
      idGenerator: ref.watch(idGeneratorProvider),
    );

@Riverpod(keepAlive: true)
InstallmentPlanChangePort installmentPlanChangePort(Ref ref) =>
    InstallmentPlanChangeAdapter(ref.watch(installmentPlanAppServiceProvider));

@Riverpod(keepAlive: true)
InstallmentRepricingAppService installmentRepricingAppService(Ref ref) =>
    InstallmentRepricingAppService(
      installments: ref.watch(installmentRepositoryProvider),
      records: DriftInstallmentRepricingRepository(
        ref.watch(appDatabaseProvider),
      ),
      referenceRates: ref.watch(referenceRateAppServiceProvider),
      plans: ref.watch(installmentPlanChangePortProvider),
      runner: ref.watch(transactionRunnerProvider),
    );

@Riverpod(keepAlive: true)
InstallmentInterestAdjustmentAppService installmentInterestAdjustmentAppService(
  Ref ref,
) => InstallmentInterestAdjustmentAppService(
  installments: ref.watch(installmentRepositoryProvider),
  records: DriftInstallmentInterestAdjustmentRepository(
    ref.watch(appDatabaseProvider),
  ),
  plans: ref.watch(installmentPlanChangePortProvider),
  runner: ref.watch(transactionRunnerProvider),
  ids: ref.watch(idGeneratorProvider),
);

@Riverpod(keepAlive: true)
BillQueryService billQueryService(Ref ref) {
  return BillQueryServiceImpl(
    bills: ref.watch(billRepositoryProvider),
    creditAccounts: ref.watch(creditAccountRepositoryProvider),
    installments: ref.watch(installmentRepositoryProvider),
    repayments: ref.watch(repaymentRepositoryProvider),
    ledger: ref.watch(creditLedgerPortProvider),
  );
}

@Riverpod(keepAlive: true)
BookRepository bookRepository(Ref ref) =>
    DriftBookRepository(ref.watch(appDatabaseProvider));

@Riverpod(keepAlive: true)
BookQueryService bookQueryService(Ref ref) =>
    BookQueryService(ref.watch(bookRepositoryProvider));

@Riverpod(keepAlive: true)
BookAppService bookAppService(Ref ref) => BookAppService(
  books: ref.watch(bookRepositoryProvider),
  transactions: ref.watch(ledgerRepositoryProvider),
  transactionRunner: ref.watch(transactionRunnerProvider),
  idGenerator: ref.watch(idGeneratorProvider),
);
