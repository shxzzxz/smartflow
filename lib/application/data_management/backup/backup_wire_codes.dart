import '../../../domain/shared/financial_data/reference_rate.dart';
import '../../../core/money/rounding_mode.dart';
import '../../../core/money/currency.dart';
import '../../../domain/credit/valobj/bill_enums.dart';
import '../../../domain/credit/valobj/credit_account_enums.dart';
import '../../../domain/credit/valobj/in_period_repricing_policy.dart';
import '../../../domain/credit/valobj/installment_enums.dart';
import '../../../domain/credit/valobj/installment_stage_rule.dart';
import '../../../domain/credit/valobj/repayment_enums.dart';
import '../../../domain/credit/valobj/tail_difference_policy.dart';
import '../../../domain/insurance/valobj/insurance_enums.dart';
import '../../../domain/intake/import/import_models.dart';
import '../../../domain/intake/import/import_persistence_models.dart';
import '../../../domain/ledger/valobj/ledger_enum.dart';
import '../../../domain/orchestration/valobj/advance_enums.dart';
import '../../../domain/orchestration/valobj/amortization_enums.dart';
import 'backup_models.dart';
import '../../../domain/investment/valobj/investment_enum.dart';

/// Enum fields in the current backup contract, after historical migrations.
/// Names match textEnum serialization; explicit codes match their domain codec.
abstract final class BackupWireCodes {
  static final _currencyCodes = Currency.values.map(
    (currency) => currency.code,
  );

  static final _stageFields = [
    _WireCodeField.names(BackupFields.stageKind, InstallmentStageKind.values),
    _WireCodeField.names(
      BackupFields.repaymentMethod,
      InstallmentRepaymentMethod.values,
      nullable: true,
    ),
    _WireCodeField.names(
      BackupFields.ratePeriod,
      InterestRatePeriod.values,
      nullable: true,
    ),
    _WireCodeField.names(
      BackupFields.accrual,
      InterestAccrualMethod.values,
      nullable: true,
    ),
    _WireCodeField.names(
      BackupFields.amountAlgorithm,
      InstallmentAmountAlgorithm.values,
      nullable: true,
    ),
    _WireCodeField.names(
      BackupFields.inPeriodRepricingPolicy,
      InPeriodRepricingPolicy.values,
      nullable: true,
    ),
    _WireCodeField.names(
      BackupFields.tailDifference,
      TailDifferencePolicy.values,
      nullable: true,
    ),
  ];

  static final _fieldsByTable = <String, List<_WireCodeField>>{
    BackupTables.investmentProducts: [
      _WireCodeField.names('kind', InvestmentProductKind.values),
      _WireCodeField(
        'exchange',
        SecurityExchange.values.map((exchange) => exchange.code),
        nullable: true,
      ),
      _WireCodeField('currencyCode', _currencyCodes),
    ],
    BackupTables.investmentPlatformAccounts: [
      _WireCodeField('currencyCode', _currencyCodes),
    ],
    BackupTables.investmentHoldings: [
      _WireCodeField.names('venue', HoldingVenue.values),
      _WireCodeField('currencyCode', _currencyCodes),
    ],
    BackupTables.investmentActivities: [
      _WireCodeField.names('kind', InvestmentActivityKind.values),
      _WireCodeField('currencyCode', _currencyCodes),
    ],
    BackupTables.accounts: [
      _WireCodeField.names(BackupFields.accountType, AccountType.values),
      _WireCodeField.names(
        BackupFields.accountSubtype,
        AccountSubtype.values,
        nullable: true,
      ),
      _WireCodeField.names(
        BackupFields.systemKey,
        SystemKey.values,
        nullable: true,
      ),
      _WireCodeField.names(BackupFields.source, AccountSource.values),
    ],
    BackupTables.transactions: [
      _WireCodeField.names(
        BackupFields.businessPurpose,
        BusinessPurpose.values,
      ),
      _WireCodeField.names(BackupFields.sourceKind, SourceKind.values),
    ],
    BackupTables.transactionLines: [
      _WireCodeField.names(BackupFields.role, TransactionRole.values),
    ],
    BackupTables.entries: [
      _WireCodeField.names(BackupFields.direction, EntryDirection.values),
    ],
    BackupTables.creditLiabilityAccounts: [
      _WireCodeField.names(
        BackupFields.kind,
        CreditLiabilityAccountKind.values,
      ),
    ],
    BackupTables.bills: [
      _WireCodeField.names(BackupFields.status, BillStatus.values),
    ],
    BackupTables.billItems: [
      _WireCodeField.names(BackupFields.itemType, BillItemType.values),
      _WireCodeField.names(
        BackupFields.billingState,
        BillItemBillingState.values,
      ),
      _WireCodeField.names(BackupFields.status, BillItemStatus.values),
    ],
    BackupTables.installmentContracts: [
      _WireCodeField.names(
        BackupFields.installmentType,
        InstallmentType.values,
      ),
      _WireCodeField.names(
        BackupFields.status,
        InstallmentContractStatus.values,
      ),
      _WireCodeField.names(BackupFields.rounding, RoundingMode.values),
    ],
    BackupTables.installmentProducts: [
      _WireCodeField.names(BackupFields.rounding, RoundingMode.values),
    ],
    BackupTables.installmentSchedules: [
      _WireCodeField.names(
        BackupFields.status,
        InstallmentScheduleStatus.values,
      ),
    ],
    BackupTables.installmentStageConfigs: _stageFields,
    BackupTables.installmentProductStageConfigs: [
      ..._stageFields,
      _WireCodeField.names(
        BackupFields.rateType,
        InterestRateType.values,
        nullable: true,
      ),
    ],
    BackupTables.installmentRepricingRecords: [
      _WireCodeField.names(
        BackupFields.status,
        InstallmentRepricingStatus.values,
      ),
      _WireCodeField.names(
        BackupFields.ratePeriod,
        InterestRatePeriod.values,
        nullable: true,
      ),
      _WireCodeField.names(
        BackupFields.referenceRateType,
        InterestRateType.referenceTypes,
        nullable: true,
      ),
    ],
    BackupTables.installmentRepricingConfigs: [
      _WireCodeField.names(
        BackupFields.referenceRateType,
        InterestRateType.referenceTypes,
      ),
    ],
    BackupTables.referenceRates: [
      _WireCodeField.names(BackupFields.type, InterestRateType.referenceTypes),
    ],
    BackupTables.repayments: [
      _WireCodeField(
        BackupFields.repaymentType,
        RepaymentType.values.map((value) => value.code),
      ),
      _WireCodeField(
        BackupFields.targetType,
        RepaymentTargetType.values.map((value) => value.code),
      ),
    ],
    BackupTables.importEntityMappings: [
      _WireCodeField.names(BackupFields.source, ImportSource.values),
      _WireCodeField.names(BackupFields.entityKind, ImportEntityKind.values),
    ],
    BackupTables.importBatches: [
      _WireCodeField.names(BackupFields.source, ImportSource.values),
      _WireCodeField.names(BackupFields.status, ImportBatchStatus.values),
    ],
    BackupTables.advanceCases: [
      _WireCodeField.names(BackupFields.scenario, AdvanceScenario.values),
      _WireCodeField.names(
        BackupFields.trackingMode,
        AdvanceTrackingMode.values,
      ),
    ],
    BackupTables.amortizationPlans: [
      _WireCodeField.names(BackupFields.kind, AmortizationKind.values),
      _WireCodeField.names(
        BackupFields.cadenceUnit,
        AmortizationCadenceUnit.values,
      ),
    ],
    BackupTables.amortizationPeriods: [
      _WireCodeField.names(
        BackupFields.status,
        AmortizationPeriodStatus.values,
      ),
    ],
    BackupTables.amortizationAllocations: [
      _WireCodeField.names(
        BackupFields.subjectType,
        AmortizationSubjectType.values,
      ),
      _WireCodeField.names(
        BackupFields.dimension,
        AmortizationAllocationDimension.values,
      ),
    ],
    BackupTables.commercialInsurances: [
      _WireCodeField('coverageCurrencyCode', _currencyCodes, nullable: true),
      _WireCodeField('premiumCurrencyCode', _currencyCodes, nullable: true),
      _WireCodeField.names(
        BackupFields.category,
        CommercialInsuranceCategory.values,
      ),
      _WireCodeField.names(
        BackupFields.premiumFrequency,
        PremiumFrequency.values,
        nullable: true,
      ),
    ],
    BackupTables.coverageResponsibilities: [
      _WireCodeField.names(BackupFields.kind, ResponsibilityKind.values),
    ],
    BackupTables.insuredPeople: [
      _WireCodeField.names(
        BackupFields.relationship,
        MemberRelationship.values,
      ),
      _WireCodeField.names(BackupFields.gender, MemberGender.values),
      _WireCodeField.names(
        BackupFields.avatarPreset,
        MemberAvatarPreset.values,
      ),
    ],
    BackupTables.socialInsurances: [
      _WireCodeField.names(
        BackupFields.insuranceType,
        SocialInsuranceType.values,
      ),
      _WireCodeField.names(
        BackupFields.participantType,
        SocialParticipantType.values,
      ),
    ],
    BackupTables.socialContributionRecords: [
      _WireCodeField(
        'contributionBaseCurrencyCode',
        _currencyCodes,
        nullable: true,
      ),
      _WireCodeField(
        'contributionAmountCurrencyCode',
        _currencyCodes,
        nullable: true,
      ),
    ],
  };

  static void validate(BackupSnapshot snapshot) {
    for (final table in _fieldsByTable.entries) {
      for (final row in snapshot.rows(table.key)) {
        for (final field in table.value) {
          final value = row[field.name];
          if (value == null && field.nullable) continue;
          if (value is! String || !field.codes.contains(value)) {
            throw BackupValidationException(
              '${table.key}.${field.name} 不是稳定 wire code。',
            );
          }
        }
      }
    }
  }
}

final class _WireCodeField {
  _WireCodeField(this.name, Iterable<String> codes, {this.nullable = false})
    : codes = Set.unmodifiable(codes);

  _WireCodeField.names(
    this.name,
    Iterable<Enum> values, {
    this.nullable = false,
  }) : codes = Set.unmodifiable(values.map((value) => value.name));

  final String name;
  final Set<String> codes;
  final bool nullable;
}
