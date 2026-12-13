import 'package:drift/drift.dart';

import 'table/investment/investment_tables.dart';
import '../../domain/investment/valobj/investment_enum.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';

import '../../domain/ledger/valobj/ledger_enum.dart';
import '../../domain/ledger/entity/book.dart';
import '../../domain/intake/import/import_models.dart';
import '../../domain/intake/import/import_persistence_models.dart';
import '../../domain/credit/valobj/bill_enums.dart';
import '../../domain/credit/valobj/credit_account_enums.dart';
import '../../domain/credit/valobj/installment_enums.dart';
import '../../domain/orchestration/valobj/advance_enums.dart';
import '../../domain/orchestration/valobj/amortization_enums.dart';
import '../../domain/insurance/valobj/insurance_enums.dart';
import 'migration/app_migration_strategy.dart';
import 'table/ledger/accounts.dart';
import 'table/analytics/asset_views.dart';
import 'table/ledger/account_reconciliation_snapshots.dart';
import 'table/app_metadata.dart';
import 'table/ledger/budgets.dart';
import 'table/ledger/books.dart';
import 'table/ledger/counterparties.dart';
import 'table/ledger/entries.dart';
import 'table/credit/credit_liability_accounts.dart';
import 'table/credit/bill_items.dart';
import 'table/credit/bill_generation_suppressions.dart';
import 'table/credit/bills.dart';
import 'table/credit/installment_contracts.dart';
import 'table/credit/installment_products.dart';
import 'table/credit/installment_product_stage_configs.dart';
import 'table/credit/installment_stage_configs.dart';
import 'table/credit/installment_schedules.dart';
import 'table/shared/reference_rates.dart';
import 'table/credit/installment_repricing_records.dart';
import 'table/credit/installment_repricing_configs.dart';
import 'table/credit/installment_interest_adjustments.dart';
import 'table/credit/installment_refund_reductions.dart';
import 'table/credit/repayment_items.dart';
import 'table/credit/repayments.dart';
import 'table/ledger/transaction_lines.dart';
import 'table/ledger/transactions.dart';
import 'table/ledger/transaction_booking_rates.dart';
import 'table/ledger/tags.dart';
import 'table/ledger/transaction_tags.dart';
import 'table/import_entity_mappings.dart';
import 'table/import_batches.dart';
import 'table/import_batch_items.dart';
import 'table/orchestration/advance_cases.dart';
import 'table/orchestration/amortization_allocations.dart';
import 'table/orchestration/amortization_periods.dart';
import 'table/orchestration/amortization_plans.dart';
import 'table/orchestration/amortization_refunds.dart';
import 'table/orchestration/amortization_terminations.dart';
import 'table/insurance/insured_people.dart';
import 'table/insurance/commercial_insurances.dart';
import 'table/insurance/commercial_insurance_insured_people.dart';
import 'table/insurance/coverage_responsibilities.dart';
import 'table/insurance/responsibility_points.dart';
import 'table/insurance/insurance_attachments.dart';
import 'table/insurance/social_insurances.dart';
import 'table/insurance/social_contribution_records.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    InvestmentPlatforms,
    InvestmentPlatformAccounts,
    InvestmentProducts,
    InvestmentHoldings,
    InvestmentActivities,
    InvestmentProjections,
    Accounts,
    Books,
    AssetViews,
    AccountReconciliationSnapshots,
    AppMetadata,
    Transactions,
    TransactionBookingRates,
    TransactionLines,
    Entries,
    Tags,
    TransactionTags,
    Counterparties,
    Budgets,
    CreditLiabilityAccounts,
    Bills,
    BillItems,
    BillGenerationSuppressions,
    InstallmentContracts,
    InstallmentProducts,
    InstallmentProductStageConfigs,
    InstallmentStageConfigs,
    InstallmentSchedules,
    ReferenceRates,
    InstallmentRepricingRecords,
    InstallmentRepricingConfigs,
    InstallmentInterestAdjustments,
    InstallmentRefundReductions,
    Repayments,
    RepaymentItems,
    ImportEntityMappings,
    ImportBatches,
    ImportBatchItems,
    AdvanceCases,
    AmortizationPlans,
    AmortizationPeriods,
    AmortizationRefunds,
    AmortizationTerminations,
    AmortizationAllocations,
    InsuredPeople,
    CommercialInsurances,
    CommercialInsuranceInsuredPeople,
    CoverageResponsibilities,
    ResponsibilityPoints,
    InsuranceAttachments,
    SocialInsurances,
    SocialContributionRecords,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  /// The first supported schema is defined by `PersistenceBaseline`.
  @override
  int get schemaVersion => 74;

  @override
  MigrationStrategy get migration => buildMigrationStrategy(this);

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: 'smartflow.sqlite',
      native: const DriftNativeOptions(
        databaseDirectory: getApplicationSupportDirectory,
      ),
    );
  }
}
