import '../../../helper/seed_currency_account.dart';
import '../../../helper/seed_booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'dart:async';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/application/orchestration/advance/query/advance_case_query_service.dart';
import 'package:smartflow/application/orchestration/advance/query/advance_business_activity_query_service.dart';
import 'package:smartflow/application/orchestration/amortization/query/amortization_plan_query_service.dart';
import 'package:smartflow/application/orchestration/amortization/query/amortization_business_activity_query_service.dart';
import 'package:smartflow/application/transaction_view/transaction_view_query_api.dart';
import 'package:smartflow/application/transaction_view/transaction_view_query_port_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/ledger/entity/transaction_group.dart';
import 'package:smartflow/domain/orchestration/valobj/advance_enums.dart';
import 'package:smartflow/domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/database/drift_transaction_runner.dart';
import 'package:smartflow/infrastructure/transaction_view/business_activity/drift_business_activity_change_source.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_line_read_repository.dart';
import 'package:smartflow/infrastructure/ledger/repository/drift_transaction_read_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_installment_repository.dart';
import 'package:smartflow/infrastructure/credit/query/drift_installment_progress_source.dart';
import 'package:smartflow/infrastructure/credit/installment_statistics_change_source.dart';
import 'package:smartflow/infrastructure/credit/mapper/installment_stage_mapper.dart';
import 'package:smartflow/infrastructure/credit/business_activity/drift_credit_business_activity_source.dart';
import 'package:smartflow/infrastructure/orchestration/advance/business_activity/drift_advance_business_activity_source.dart';
import 'package:smartflow/infrastructure/orchestration/amortization/business_activity/drift_amortization_business_activity_source.dart';
import 'package:smartflow/infrastructure/orchestration/repository/drift_advance_case_repository.dart';
import 'package:smartflow/infrastructure/orchestration/repository/drift_amortization_repository.dart';
import 'package:smartflow/application/transaction_view/business_activity/source/advance_business_activity_source.dart';
import 'package:smartflow/application/transaction_view/business_activity/source/amortization_business_activity_source.dart';
import 'package:smartflow/application/transaction_view/business_activity/source/credit_business_activity_source.dart';
import 'package:smartflow/infrastructure/transaction_view/business_activity/drift_ledger_business_activity_source.dart';

import '../../../helper/test_app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = createTestDatabase();
    await seedCurrencyAccount(db, 'credit-account');
  });

  tearDown(() => db.close());

  group('DriftLedgerBusinessActivitySource', () {
    test(
      'returns only ownerless top-level anchors with filters and limits',
      () async {
        await _insertTransaction(
          db,
          id: 'ledger-old',
          occurredAt: DateTime(2026, 10, 1),
          counterpartyId: 'counterparty-1',
        );
        await _insertLine(
          db,
          id: 'ledger-old-food',
          transactionId: 'ledger-old',
          lineNo: 1,
          role: TransactionRole.category,
          accountId: 'food',
          amountMinor: 1000,
        );
        await _insertLine(
          db,
          id: 'ledger-old-cash',
          transactionId: 'ledger-old',
          lineNo: 2,
          role: TransactionRole.settlementOut,
          accountId: 'cash',
          amountMinor: 1000,
        );
        await db
            .into(db.tags)
            .insert(TagsCompanion.insert(id: 'tag-1', name: 'work'));
        await db
            .into(db.transactionTags)
            .insert(
              TransactionTagsCompanion.insert(
                transactionId: 'ledger-old',
                tagId: 'tag-1',
              ),
            );
        await _insertTransaction(
          db,
          id: 'ledger-new',
          occurredAt: DateTime(2026, 10, 3),
        );
        await _insertLine(
          db,
          id: 'ledger-new-travel',
          transactionId: 'ledger-new',
          lineNo: 1,
          role: TransactionRole.category,
          accountId: 'travel',
          amountMinor: 2000,
        );
        await _insertTransaction(
          db,
          id: 'owned',
          occurredAt: DateTime(2026, 10, 4),
          ownerType: 'orchestration.advance',
          ownerId: 'advance-1',
        );
        await _insertTransaction(
          db,
          id: 'child',
          occurredAt: DateTime(2026, 10, 5),
          parentTransactionId: 'ledger-new',
        );

        final source = DriftLedgerBusinessActivitySource(db);
        final firstPage = await source.findCandidatePage(
          _query(limit: 1, occurredUntil: DateTime(2026, 11)),
        );

        expect(firstPage.hasMore, isTrue);
        expect(firstPage.candidates.first.displayTransactionId, 'ledger-new');
        final secondPage = await source.findCandidatePage(
          _query(
            limit: 1,
            before: BusinessActivityCursor(
              activityAt: DateTime(2026, 10, 3),
              activityKey: const BusinessActivityKey.transactionGroup(
                'ledger-new',
              ),
            ),
          ),
        );
        expect(secondPage.hasMore, isFalse);
        expect(secondPage.candidates.single.displayTransactionId, 'ledger-old');

        final filtered = await source.findCandidatePage(
          _query(categoryAccountIds: const {'food'}),
        );
        expect(
          filtered.candidates.map((anchor) => anchor.displayTransactionId),
          ['ledger-old'],
        );
        expect(
          (await source.findCandidatePage(
            _query(settlementAccountIds: const {'cash'}),
          )).candidates.map((anchor) => anchor.displayTransactionId),
          ['ledger-old'],
        );
        expect(
          (await source.findCandidatePage(
            _query(tagIds: const {'tag-1'}),
          )).candidates.map((anchor) => anchor.displayTransactionId),
          ['ledger-old'],
        );
        expect(
          (await source.findCandidatePage(
            _query(untaggedOnly: true),
          )).candidates.map((anchor) => anchor.displayTransactionId),
          ['ledger-new'],
        );
        expect(
          (await source.findCandidatePage(
            _query(counterpartyId: 'counterparty-1'),
          )).candidates.map((anchor) => anchor.displayTransactionId),
          ['ledger-old'],
        );
      },
    );
  });

  group('AdvanceBusinessActivitySource', () {
    test(
      'anchors the top-level advance and batches its outstanding facts',
      () async {
        await db
            .into(db.advanceCases)
            .insert(
              AdvanceCasesCompanion.insert(
                id: 'advance-1',
                scenario: AdvanceScenario.aa,
                trackingMode: AdvanceTrackingMode.itemized,
                aaPeopleCount: const Value(3),
              ),
            );
        await _insertTransaction(
          db,
          id: 'advance-parent',
          occurredAt: DateTime(2026, 10, 10),
          businessPurpose: BusinessPurpose.advance,
          ownerType: 'orchestration.advance',
          ownerId: 'advance-1',
          amountMinor: 10000,
        );
        await _insertLine(
          db,
          id: 'advance-receivable',
          transactionId: 'advance-parent',
          lineNo: 1,
          role: TransactionRole.receivable,
          accountId: 'receivable',
          amountMinor: 9000,
        );
        await _insertTransaction(
          db,
          id: 'advance-refund',
          occurredAt: DateTime(2026, 10, 11),
          businessPurpose: BusinessPurpose.refund,
          parentTransactionId: 'advance-parent',
          ownerType: 'orchestration.advance',
          ownerId: 'advance-1',
        );
        await _insertLine(
          db,
          id: 'advance-refund-receivable',
          transactionId: 'advance-refund',
          lineNo: 1,
          role: TransactionRole.receivable,
          accountId: 'receivable',
          amountMinor: 1000,
        );
        await _insertTransaction(
          db,
          id: 'advance-collection',
          occurredAt: DateTime(2026, 10, 12),
          businessPurpose: BusinessPurpose.advanceCollection,
          parentTransactionId: 'advance-parent',
          ownerType: 'orchestration.advance',
          ownerId: 'advance-1',
        );
        await _insertLine(
          db,
          id: 'advance-collection-cash',
          transactionId: 'advance-collection',
          lineNo: 1,
          role: TransactionRole.settlementIn,
          accountId: 'cash',
          amountMinor: 4000,
        );

        final source = AdvanceBusinessActivitySource(
          _advanceQuery(db),
          _advanceCases(db),
          _TransactionBatchQuery(db),
        );
        final page = await source.findCandidatePage(_query());

        expect(page.candidates, hasLength(1));
        expect(page.candidates.single.displayTransactionId, 'advance-parent');
        expect(
          page.candidates.single.activityKey,
          const BusinessActivityKey(
            type: 'orchestration.advance',
            id: 'advance-1',
          ),
        );
        final summary =
            (await _findSummaries(
                  source,
                  page.candidates,
                ))[page.candidates.single.activityKey]
                as AdvanceBusinessActivitySummary;
        expect(summary.scenario, AdvanceScenario.aa);
        expect(summary.trackingMode, AdvanceTrackingMode.itemized);
        expect(summary.aaPeopleCount, 3);
        expect(
          summary.outstanding,
          const Money(minorUnits: 4000, currency: Currency.cny),
        );
        expect(summary.isClosed, isFalse);
      },
    );
  });

  group('AmortizationBusinessActivitySource', () {
    test(
      'uses the initial transaction and original plan categories as anchor facts',
      () async {
        for (final (id, occurredAt, purpose) in [
          ('plan-initial', DateTime(2026, 10, 7), BusinessPurpose.transfer),
          ('plan-refund', DateTime(2026, 10, 8), BusinessPurpose.transfer),
          ('plan-period', DateTime(2026, 10, 9), BusinessPurpose.dailyExpense),
        ]) {
          await _insertTransaction(
            db,
            id: id,
            occurredAt: occurredAt,
            businessPurpose: purpose,
            ownerType: 'orchestration.amortization',
            ownerId: 'plan-1',
          );
        }
        await db
            .into(db.amortizationPlans)
            .insert(
              AmortizationPlansCompanion.insert(
                id: 'plan-1',
                kind: AmortizationKind.prepaidExpense,
                deferralAccountId: 'prepaid',
                totalAmountMinor: 10000,
                cadenceUnit: AmortizationCadenceUnit.monthly,
                cadenceInterval: 1,
                firstRecognitionAt: DateTime(2026, 11),
                recognitionCount: 1,
                initialTransactionId: 'plan-initial',
              ),
            );
        await db
            .into(db.amortizationPeriods)
            .insert(
              AmortizationPeriodsCompanion.insert(
                id: 'plan-1:1',
                planId: 'plan-1',
                sequenceNo: 1,
                dueAt: DateTime(2026, 11),
                amountMinor: 0,
                status: AmortizationPeriodStatus.zero,
              ),
            );
        await db
            .into(db.amortizationRefunds)
            .insert(
              AmortizationRefundsCompanion.insert(
                id: 'refund-1',
                planId: 'plan-1',
                transferTransactionId: 'plan-refund',
              ),
            );
        await _insertAmortizationAllocation(
          db,
          id: 'plan-funding',
          subjectType: AmortizationSubjectType.plan,
          subjectId: 'plan-1',
          dimension: AmortizationAllocationDimension.funding,
          accountId: 'cash',
          amountMinor: 10000,
        );
        await _insertAmortizationAllocation(
          db,
          id: 'plan-category',
          subjectType: AmortizationSubjectType.plan,
          subjectId: 'plan-1',
          dimension: AmortizationAllocationDimension.category,
          accountId: 'software',
          amountMinor: 10000,
        );
        await _insertAmortizationAllocation(
          db,
          id: 'refund-category',
          subjectType: AmortizationSubjectType.refund,
          subjectId: 'refund-1',
          dimension: AmortizationAllocationDimension.category,
          accountId: 'software',
          amountMinor: 10000,
        );
        await _insertAmortizationAllocation(
          db,
          id: 'refund-settlement',
          subjectType: AmortizationSubjectType.refund,
          subjectId: 'refund-1',
          dimension: AmortizationAllocationDimension.settlement,
          accountId: 'cash',
          amountMinor: 10000,
        );

        final source = AmortizationBusinessActivitySource(
          _amortizationQuery(db),
          _amortizationPlans(db),
        );
        final page = await source.findCandidatePage(
          _query(categoryAccountIds: const {'software'}),
        );

        expect(page.candidates, hasLength(1));
        expect(page.candidates.single.displayTransactionId, 'plan-initial');
        final key = page.candidates.single.activityKey;
        final summary =
            (await _findSummaries(source, page.candidates))[key]
                as AmortizationBusinessActivitySummary;
        expect(summary.status, AmortizationStatus.completed);
        expect(
          summary.originalAmount,
          const Money(minorUnits: 10000, currency: Currency.cny),
        );
        expect(summary.remainingAmount, Money.zero(Currency.cny));
        expect(summary.totalPeriodCount, 1);
        expect(summary.categoryAccountIds, ['software']);
      },
    );

    test(
      'matches any termination projection before limiting and returns one plan',
      () async {
        await _insertTransaction(
          db,
          id: 'plan-initial',
          occurredAt: DateTime(2026, 10, 1),
          businessPurpose: BusinessPurpose.transfer,
          ownerType: 'orchestration.amortization',
          ownerId: 'plan-1',
        );
        await _insertTransaction(
          db,
          id: 'termination-recognition',
          occurredAt: DateTime(2026, 10, 15),
          businessPurpose: BusinessPurpose.dailyExpense,
          ownerType: 'orchestration.amortization',
          ownerId: 'plan-1',
        );
        await _insertTransaction(
          db,
          id: 'termination-return',
          occurredAt: DateTime(2026, 10, 15),
          businessPurpose: BusinessPurpose.transfer,
          ownerType: 'orchestration.amortization',
          ownerId: 'plan-1',
        );
        await _insertTransaction(
          db,
          id: 'newer-initial',
          occurredAt: DateTime(2026, 10, 20),
          businessPurpose: BusinessPurpose.transfer,
          ownerType: 'orchestration.amortization',
          ownerId: 'plan-2',
        );
        await db
            .into(db.amortizationPlans)
            .insert(
              AmortizationPlansCompanion.insert(
                id: 'plan-1',
                kind: AmortizationKind.prepaidExpense,
                deferralAccountId: 'prepaid',
                totalAmountMinor: 10000,
                cadenceUnit: AmortizationCadenceUnit.monthly,
                cadenceInterval: 1,
                firstRecognitionAt: DateTime(2026, 11),
                recognitionCount: 1,
                initialTransactionId: 'plan-initial',
              ),
            );
        await db
            .into(db.amortizationPlans)
            .insert(
              AmortizationPlansCompanion.insert(
                id: 'plan-2',
                kind: AmortizationKind.prepaidExpense,
                deferralAccountId: 'prepaid',
                totalAmountMinor: 10000,
                cadenceUnit: AmortizationCadenceUnit.monthly,
                cadenceInterval: 1,
                firstRecognitionAt: DateTime(2026, 11),
                recognitionCount: 1,
                initialTransactionId: 'newer-initial',
              ),
            );
        await db
            .into(db.amortizationTerminations)
            .insert(
              AmortizationTerminationsCompanion.insert(
                id: 'termination-1',
                planId: 'plan-1',
                terminatedAt: DateTime(2026, 10, 15),
                recognitionTransactionId: const Value(
                  'termination-recognition',
                ),
                returnTransactionId: const Value('termination-return'),
              ),
            );
        await _insertAmortizationAllocation(
          db,
          id: 'termination-category-allocation',
          subjectType: AmortizationSubjectType.termination,
          subjectId: 'termination-1',
          dimension: AmortizationAllocationDimension.category,
          accountId: 'termination-category',
          amountMinor: 1000,
        );
        await _insertLine(
          db,
          id: 'termination-recognition-category',
          transactionId: 'termination-recognition',
          lineNo: 1,
          role: TransactionRole.category,
          accountId: 'recognition-category',
          amountMinor: 9000,
        );
        await _insertLine(
          db,
          id: 'termination-return-settlement',
          transactionId: 'termination-return',
          lineNo: 1,
          role: TransactionRole.settlementOut,
          accountId: 'return-bank',
          amountMinor: 1000,
        );
        final source = AmortizationBusinessActivitySource(
          _amortizationQuery(db),
          _amortizationPlans(db),
        );

        final categoryPage = await source.findCandidatePage(
          _query(limit: 1, categoryAccountIds: const {'termination-category'}),
        );
        final settlementPage = await source.findCandidatePage(
          _query(limit: 1, settlementAccountIds: const {'return-bank'}),
        );
        final recognitionPage = await source.findCandidatePage(
          _query(limit: 1, categoryAccountIds: const {'recognition-category'}),
        );

        expect(categoryPage.candidates, hasLength(1));
        expect(
          categoryPage.candidates.single.displayTransactionId,
          'plan-initial',
        );
        expect(categoryPage.hasMore, isFalse);
        expect(settlementPage.candidates, hasLength(1));
        expect(
          settlementPage.candidates.single.displayTransactionId,
          'plan-initial',
        );
        expect(recognitionPage.candidates, hasLength(1));
        expect(
          recognitionPage.candidates.single.displayTransactionId,
          'plan-initial',
        );
      },
    );
  });

  group('CreditBusinessActivitySource', () {
    test(
      'excludes record-only installments and transactionless repayments',
      () async {
        await _insertTransaction(
          db,
          id: 'purchase-tx',
          occurredAt: DateTime(2026, 10, 4),
          ownerType: installmentOwnerType,
          ownerId: 'purchase-contract',
        );
        await _insertTransaction(
          db,
          id: 'loan-tx',
          occurredAt: DateTime(2026, 10, 2),
          ownerType: installmentOwnerType,
          ownerId: 'loan-contract',
        );
        await _insertTransaction(
          db,
          id: 'repayment-tx',
          occurredAt: DateTime(2026, 10, 3),
          businessPurpose: BusinessPurpose.debtRepayment,
          ownerType: creditRepaymentOwnerType,
          ownerId: 'repayment-1',
        );
        await _insertContract(
          db,
          id: 'purchase-contract',
          type: InstallmentType.purchase,
          sourceRefId: 'purchase-tx',
          principalMinor: 12000,
        );
        await _insertContract(
          db,
          id: 'loan-contract',
          type: InstallmentType.disbursement,
          sourceRefId: 'loan-tx',
          principalMinor: 20000,
        );
        await _insertContract(
          db,
          id: 'record-loan',
          type: InstallmentType.disbursement,
          principalMinor: 30000,
        );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'repayment-1',
                repaymentType: RepaymentType.unattributed.code,
                targetType: RepaymentTargetType.account.code,
                targetId: 'credit-account',
                transactionId: const Value('repayment-tx'),
                repaymentDate: DateTime(2026, 10, 3),
              ),
            );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'record-repayment',
                repaymentType: RepaymentType.installment.code,
                targetType: RepaymentTargetType.bill.code,
                targetId: 'bill-1',
                generatedContractId: const Value('generated-contract'),
                repaymentDate: DateTime(2026, 10, 5),
              ),
            );
        await db
            .into(db.installmentSchedules)
            .insert(
              InstallmentSchedulesCompanion.insert(
                id: 'schedule-paid',
                contractId: 'purchase-contract',
                periodNo: 1,
                expectedRepaymentDate: DateTime(2026, 11),
                expectedPrincipalMinor: const Value(6000),
                status: InstallmentScheduleStatus.paid,
              ),
            );
        await db
            .into(db.installmentSchedules)
            .insert(
              InstallmentSchedulesCompanion.insert(
                id: 'schedule-pending',
                contractId: 'purchase-contract',
                periodNo: 2,
                expectedRepaymentDate: DateTime(2026, 12),
                expectedPrincipalMinor: const Value(6000),
                status: InstallmentScheduleStatus.pending,
              ),
            );

        final source = CreditBusinessActivitySource(
          _creditQuery(db),
          _installmentQuery(db),
        );
        final firstPage = await source.findCandidatePage(_query(limit: 2));
        expect(
          firstPage.candidates
              .take(2)
              .map((anchor) => anchor.displayTransactionId),
          ['purchase-tx', 'repayment-tx'],
        );
        expect(firstPage.hasMore, isTrue);
        final contractKey = firstPage.candidates.first.activityKey;
        final creditSummary =
            (await _findSummariesForKeys(source, {contractKey}))[contractKey]
                as InstallmentBusinessActivitySummary;
        expect(creditSummary.installmentType, InstallmentType.purchase);
        expect(creditSummary.completedPeriodCount, 1);
        expect(creditSummary.totalPeriodCount, 2);
        expect(
          creditSummary.remainingPrincipal,
          const Money(minorUnits: 6000, currency: Currency.cny),
        );
        final allKeys = {
          for (final anchor in firstPage.candidates) anchor.activityKey,
        };
        final summaries = await _findSummariesForKeys(source, allKeys);
        expect(summaries.keys, containsAll(allKeys));
        expect(
          summaries[const BusinessActivityKey(
            type: creditRepaymentOwnerType,
            id: 'repayment-1',
          )],
          isA<RepaymentBusinessActivitySummary>(),
        );

        final secondPage = await source.findCandidatePage(
          _query(
            limit: 2,
            before: BusinessActivityCursor(
              activityAt: firstPage.candidates[1].activityAt,
              activityKey: firstPage.candidates[1].activityKey,
            ),
          ),
        );
        expect(secondPage.hasMore, isFalse);
        expect(
          secondPage.candidates.map((anchor) => anchor.displayTransactionId),
          ['loan-tx'],
        );
      },
    );

    test(
      'anchors bill and unattributed repayments but not prepayments',
      () async {
        await _insertRepaymentTransaction(
          db,
          id: 'bill-repayment-tx',
          repaymentId: 'bill-repayment',
          occurredAt: DateTime(2026, 10, 4),
        );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'bill-repayment',
                repaymentType: RepaymentType.bill.code,
                targetType: RepaymentTargetType.bill.code,
                targetId: 'bill-1',
                transactionId: const Value('bill-repayment-tx'),
                repaymentDate: DateTime(2026, 10, 4),
              ),
            );
        await _insertRepaymentTransaction(
          db,
          id: 'prepayment-tx',
          repaymentId: 'prepayment',
          occurredAt: DateTime(2026, 10, 5),
        );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'prepayment',
                repaymentType: RepaymentType.prepayment.code,
                targetType: RepaymentTargetType.contract.code,
                targetId: 'contract-1',
                transactionId: const Value('prepayment-tx'),
                repaymentDate: DateTime(2026, 10, 5),
              ),
            );
        await _insertRepaymentTransaction(
          db,
          id: 'unattributed-tx',
          repaymentId: 'unattributed',
          occurredAt: DateTime(2026, 10, 6),
        );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'unattributed',
                repaymentType: RepaymentType.unattributed.code,
                targetType: RepaymentTargetType.account.code,
                targetId: 'credit-account',
                transactionId: const Value('unattributed-tx'),
                repaymentDate: DateTime(2026, 10, 6),
              ),
            );

        final source = CreditBusinessActivitySource(
          _creditQuery(db),
          _installmentQuery(db),
        );
        final page = await source.findCandidatePage(_query());

        expect(page.candidates.map((anchor) => anchor.displayTransactionId), [
          'unattributed-tx',
          'bill-repayment-tx',
        ]);

        final summaries = await _creditQuery(db).findRepaymentSummaries({
          'bill-repayment',
          'prepayment',
          'unattributed',
        });
        expect(
          summaries['bill-repayment']!.role,
          BusinessActivityItemRole.origin,
        );
        expect(summaries['bill-repayment']!.activityId, 'bill-repayment');
        expect(
          summaries['prepayment']!.role,
          BusinessActivityItemRole.followUp,
        );
        expect(summaries['prepayment']!.activityType, installmentOwnerType);
        expect(summaries['prepayment']!.activityId, 'contract-1');
        expect(
          summaries['unattributed']!.role,
          BusinessActivityItemRole.origin,
        );
      },
    );

    test('deducts allocated principal from partially paid schedules', () async {
      await _insertTransaction(
        db,
        id: 'purchase-tx',
        occurredAt: DateTime(2026, 10, 4),
        ownerType: installmentOwnerType,
        ownerId: 'contract-1',
      );
      await _insertContract(
        db,
        id: 'contract-1',
        type: InstallmentType.purchase,
        sourceRefId: 'purchase-tx',
        principalMinor: 100000,
      );
      await db
          .into(db.installmentSchedules)
          .insert(
            InstallmentSchedulesCompanion.insert(
              id: 'schedule-1',
              contractId: 'contract-1',
              periodNo: 1,
              expectedRepaymentDate: DateTime(2026, 11),
              expectedPrincipalMinor: const Value(100000),
              status: InstallmentScheduleStatus.partiallyPaid,
            ),
          );
      await db
          .into(db.bills)
          .insert(
            BillsCompanion.insert(
              id: 'bill-1',
              accountId: 'credit-account',
              period: 202610,
              status: BillStatus.billed,
            ),
          );
      await db
          .into(db.billItems)
          .insert(
            BillItemsCompanion.insert(
              id: 'bill-item-1',
              billId: 'bill-1',
              itemType: BillItemType.installment,
              contractId: const Value('contract-1'),
              scheduleId: const Value('schedule-1'),
              repaymentDate: DateTime(2026, 11),
              expectedPrincipalMinor: 100000,
              expectedInterestMinor: 0,
              expectedFeeMinor: 0,
              status: BillItemStatus.partiallyPaid,
            ),
          );
      await db
          .into(db.repayments)
          .insert(
            RepaymentsCompanion.insert(
              id: 'repayment-1',
              repaymentType: RepaymentType.bill.code,
              targetType: RepaymentTargetType.bill.code,
              targetId: 'bill-1',
              repaymentDate: DateTime(2026, 10, 20),
            ),
          );
      await db
          .into(db.repaymentItems)
          .insert(
            RepaymentItemsCompanion.insert(
              id: 'repayment-item-1',
              repaymentId: 'repayment-1',
              billItemId: const Value('bill-item-1'),
              allocatedPrincipalMinor: 40000,
              allocatedInterestMinor: 0,
              allocatedFeeMinor: 0,
              allocatedDiscountMinor: 0,
            ),
          );

      final source = CreditBusinessActivitySource(
        _creditQuery(db),
        _installmentQuery(db),
      );
      final key = const BusinessActivityKey(
        type: installmentOwnerType,
        id: 'contract-1',
      );
      final summary =
          (await _findSummariesForKeys(source, {key}))[key]
              as InstallmentBusinessActivitySummary;

      expect(
        summary.remainingPrincipal,
        const Money(minorUnits: 60000, currency: Currency.cny),
      );
    });

    test(
      'merges allocations when one schedule projects to multiple bills',
      () async {
        await _insertTransaction(
          db,
          id: 'purchase-tx',
          occurredAt: DateTime(2026, 10, 4),
          ownerType: installmentOwnerType,
          ownerId: 'contract-1',
        );
        await _insertContract(
          db,
          id: 'contract-1',
          type: InstallmentType.purchase,
          sourceRefId: 'purchase-tx',
          principalMinor: 100000,
        );
        await db
            .into(db.installmentSchedules)
            .insert(
              InstallmentSchedulesCompanion.insert(
                id: 'schedule-1',
                contractId: 'contract-1',
                periodNo: 1,
                expectedRepaymentDate: DateTime(2026, 11),
                expectedPrincipalMinor: const Value(100000),
                status: InstallmentScheduleStatus.partiallyPaid,
              ),
            );
        for (final suffix in ['a', 'b']) {
          final billId = 'bill-$suffix';
          await db
              .into(db.bills)
              .insert(
                BillsCompanion.insert(
                  id: billId,
                  accountId: 'credit-account',
                  period: suffix == 'a' ? 202610 : 202611,
                  status: BillStatus.billed,
                ),
              );
          await db
              .into(db.billItems)
              .insert(
                BillItemsCompanion.insert(
                  id: 'bill-item-$suffix',
                  billId: billId,
                  itemType: BillItemType.installment,
                  contractId: const Value('contract-1'),
                  scheduleId: const Value('schedule-1'),
                  repaymentDate: DateTime(2026, 11),
                  expectedPrincipalMinor: 100000,
                  expectedInterestMinor: 0,
                  expectedFeeMinor: 0,
                  status: BillItemStatus.partiallyPaid,
                ),
              );
        }
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'repayment-a',
                repaymentType: RepaymentType.bill.code,
                targetType: RepaymentTargetType.bill.code,
                targetId: 'bill-a',
                repaymentDate: DateTime(2026, 10, 20),
              ),
            );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'repayment-b',
                repaymentType: RepaymentType.bill.code,
                targetType: RepaymentTargetType.bill.code,
                targetId: 'bill-b',
                repaymentDate: DateTime(2026, 10, 21),
              ),
            );
        await db
            .into(db.repaymentItems)
            .insert(
              RepaymentItemsCompanion.insert(
                id: 'repayment-item-a',
                repaymentId: 'repayment-a',
                billItemId: const Value('bill-item-a'),
                allocatedPrincipalMinor: 30000,
                allocatedInterestMinor: 0,
                allocatedFeeMinor: 0,
                allocatedDiscountMinor: 0,
              ),
            );
        await db
            .into(db.repayments)
            .insert(
              RepaymentsCompanion.insert(
                id: 'repayment-direct',
                repaymentType: RepaymentType.prepayment.code,
                targetType: RepaymentTargetType.contract.code,
                targetId: 'contract-1',
                repaymentDate: DateTime(2026, 10, 22),
              ),
            );
        await db
            .into(db.repaymentItems)
            .insert(
              RepaymentItemsCompanion.insert(
                id: 'repayment-item-direct',
                repaymentId: 'repayment-direct',
                allocatedPrincipalMinor: 5000,
                allocatedInterestMinor: 100,
                allocatedFeeMinor: 20,
                allocatedDiscountMinor: 0,
              ),
            );
        await db
            .into(db.repaymentItems)
            .insert(
              RepaymentItemsCompanion.insert(
                id: 'repayment-item-b',
                repaymentId: 'repayment-b',
                billItemId: const Value('bill-item-b'),
                allocatedPrincipalMinor: 40000,
                allocatedInterestMinor: 0,
                allocatedFeeMinor: 0,
                allocatedDiscountMinor: 0,
              ),
            );

        final source = CreditBusinessActivitySource(
          _creditQuery(db),
          _installmentQuery(db),
        );
        final key = const BusinessActivityKey(
          type: installmentOwnerType,
          id: 'contract-1',
        );
        final summary =
            (await _findSummariesForKeys(source, {key}))[key]
                as InstallmentBusinessActivitySummary;

        expect(summary.totalPeriodCount, 1);
        expect(summary.completedPeriodCount, 0);
        expect(
          summary.remainingPrincipal,
          const Money(minorUnits: 30000, currency: Currency.cny),
        );
        final installment = await _installmentQuery(
          db,
        ).findInstallment('contract-1');
        expect(
          installment!.repaymentProgress.repaid.principal,
          const Money(minorUnits: 75000, currency: Currency.cny),
        );
      },
    );

    test('watches repayment table changes independently', () async {
      await _insertTransaction(
        db,
        id: 'repayment-tx',
        occurredAt: DateTime(2026, 10, 4),
        businessPurpose: BusinessPurpose.debtRepayment,
        ownerType: creditRepaymentOwnerType,
        ownerId: 'repayment-1',
      );
      final source = CreditBusinessActivitySource(
        _creditQuery(db),
        _installmentQuery(db),
      );
      final service = BusinessActivityQueryServiceImpl(
        sources: [source],
        transactionQuery: _TransactionBatchQuery(db),
        transactionRunner: DriftTransactionRunner(db),
        changes: DriftBusinessActivityChangeSource(db),
      );
      final iterator = StreamIterator(service.watchPage(_query()));

      expect(await iterator.moveNext(), isTrue);
      expect(iterator.current.items, isEmpty);

      await db
          .into(db.repayments)
          .insert(
            RepaymentsCompanion.insert(
              id: 'repayment-1',
              repaymentType: RepaymentType.unattributed.code,
              targetType: RepaymentTargetType.account.code,
              targetId: 'credit-account',
              transactionId: const Value('repayment-tx'),
              repaymentDate: DateTime(2026, 10, 4),
            ),
          );

      expect(await iterator.moveNext(), isTrue);
      expect(
        iterator.current.items.single.displayTransactionId,
        'repayment-tx',
      );
      await iterator.cancel();
    });
  });

  test('query service merges sources with one stable cursor chain', () async {
    await _insertTransaction(
      db,
      id: 'ledger-tx',
      occurredAt: DateTime(2026, 10, 5, 12),
    );
    await db
        .into(db.advanceCases)
        .insert(
          AdvanceCasesCompanion.insert(
            id: 'advance-1',
            scenario: AdvanceScenario.reimbursement,
            trackingMode: AdvanceTrackingMode.account,
            receivableAccountId: const Value('receivable'),
          ),
        );
    await _insertTransaction(
      db,
      id: 'advance-tx',
      occurredAt: DateTime(2026, 10, 5, 12),
      businessPurpose: BusinessPurpose.advance,
      ownerType: 'orchestration.advance',
      ownerId: 'advance-1',
    );
    await _insertLine(
      db,
      id: 'advance-tx-receivable',
      transactionId: 'advance-tx',
      lineNo: 1,
      role: TransactionRole.receivable,
      accountId: 'receivable',
      amountMinor: 5000,
    );
    await _insertTransaction(
      db,
      id: 'amortization-tx',
      occurredAt: DateTime(2026, 10, 5, 12),
      businessPurpose: BusinessPurpose.transfer,
      ownerType: 'orchestration.amortization',
      ownerId: 'plan-1',
    );
    await db
        .into(db.amortizationPlans)
        .insert(
          AmortizationPlansCompanion.insert(
            id: 'plan-1',
            kind: AmortizationKind.deferredIncome,
            deferralAccountId: 'deferred',
            totalAmountMinor: 3000,
            cadenceUnit: AmortizationCadenceUnit.monthly,
            cadenceInterval: 1,
            firstRecognitionAt: DateTime(2026, 11),
            recognitionCount: 1,
            initialTransactionId: 'amortization-tx',
          ),
        );
    await db
        .into(db.amortizationPeriods)
        .insert(
          AmortizationPeriodsCompanion.insert(
            id: 'plan-1:1',
            planId: 'plan-1',
            sequenceNo: 1,
            dueAt: DateTime(2026, 11),
            amountMinor: 3000,
            status: AmortizationPeriodStatus.pending,
          ),
        );
    await _insertAmortizationAllocation(
      db,
      id: 'merge-plan-funding',
      subjectType: AmortizationSubjectType.plan,
      subjectId: 'plan-1',
      dimension: AmortizationAllocationDimension.funding,
      accountId: 'cash',
      amountMinor: 3000,
    );
    await _insertAmortizationAllocation(
      db,
      id: 'merge-plan-category',
      subjectType: AmortizationSubjectType.plan,
      subjectId: 'plan-1',
      dimension: AmortizationAllocationDimension.category,
      accountId: 'software',
      amountMinor: 3000,
    );
    await _insertAmortizationAllocation(
      db,
      id: 'merge-period-category',
      subjectType: AmortizationSubjectType.period,
      subjectId: 'plan-1:1',
      dimension: AmortizationAllocationDimension.category,
      accountId: 'software',
      amountMinor: 3000,
    );
    await _insertTransaction(
      db,
      id: 'repayment-tx',
      occurredAt: DateTime(2026, 10, 5, 12),
      businessPurpose: BusinessPurpose.debtRepayment,
      ownerType: creditRepaymentOwnerType,
      ownerId: 'repayment-1',
    );
    await db
        .into(db.repayments)
        .insert(
          RepaymentsCompanion.insert(
            id: 'repayment-1',
            repaymentType: RepaymentType.unattributed.code,
            targetType: RepaymentTargetType.account.code,
            targetId: 'credit-account',
            transactionId: const Value('repayment-tx'),
            repaymentDate: DateTime(2026, 10, 2),
          ),
        );

    final service = BusinessActivityQueryServiceImpl(
      transactionRunner: DriftTransactionRunner(db),
      changes: DriftBusinessActivityChangeSource(db),
      sources: [
        DriftLedgerBusinessActivitySource(db),
        AdvanceBusinessActivitySource(
          _advanceQuery(db),
          _advanceCases(db),
          _TransactionBatchQuery(db),
        ),
        AmortizationBusinessActivitySource(
          _amortizationQuery(db),
          _amortizationPlans(db),
        ),
        CreditBusinessActivitySource(_creditQuery(db), _installmentQuery(db)),
      ],
      transactionQuery: _TransactionBatchQuery(db),
    );
    final firstPage = await service.findPage(_query(limit: 2));
    expect(firstPage.items.map((item) => item.displayTransactionId), [
      'amortization-tx',
      'advance-tx',
    ]);
    expect(firstPage.hasMore, isTrue);

    final secondPage = await service.findPage(
      _query(limit: 2, before: firstPage.nextCursor),
    );
    expect(secondPage.items.map((item) => item.displayTransactionId), [
      'ledger-tx',
      'repayment-tx',
    ]);
    expect(secondPage.hasMore, isFalse);
  });

  test('watchSummaries reacts to summary-only source table changes', () async {
    await _insertTransaction(
      db,
      id: 'amortization-tx',
      occurredAt: DateTime(2026, 10, 4),
      businessPurpose: BusinessPurpose.transfer,
      ownerType: 'orchestration.amortization',
      ownerId: 'plan-1',
    );
    await db
        .into(db.amortizationPlans)
        .insert(
          AmortizationPlansCompanion.insert(
            id: 'plan-1',
            kind: AmortizationKind.prepaidExpense,
            deferralAccountId: 'prepaid',
            totalAmountMinor: 3000,
            cadenceUnit: AmortizationCadenceUnit.monthly,
            cadenceInterval: 1,
            firstRecognitionAt: DateTime(2026, 11),
            recognitionCount: 1,
            initialTransactionId: 'amortization-tx',
          ),
        );
    await db
        .into(db.amortizationPeriods)
        .insert(
          AmortizationPeriodsCompanion.insert(
            id: 'plan-1:1',
            planId: 'plan-1',
            sequenceNo: 1,
            dueAt: DateTime(2026, 11),
            amountMinor: 3000,
            status: AmortizationPeriodStatus.pending,
          ),
        );
    await _insertAmortizationAllocation(
      db,
      id: 'watch-plan-funding',
      subjectType: AmortizationSubjectType.plan,
      subjectId: 'plan-1',
      dimension: AmortizationAllocationDimension.funding,
      accountId: 'cash',
      amountMinor: 3000,
    );
    await _insertAmortizationAllocation(
      db,
      id: 'watch-plan-category',
      subjectType: AmortizationSubjectType.plan,
      subjectId: 'plan-1',
      dimension: AmortizationAllocationDimension.category,
      accountId: 'software',
      amountMinor: 3000,
    );
    await _insertAmortizationAllocation(
      db,
      id: 'watch-period-category',
      subjectType: AmortizationSubjectType.period,
      subjectId: 'plan-1:1',
      dimension: AmortizationAllocationDimension.category,
      accountId: 'software',
      amountMinor: 3000,
    );
    final amortizationSource = AmortizationBusinessActivitySource(
      _amortizationQuery(db),
      _amortizationPlans(db),
    );
    final service = BusinessActivityQueryServiceImpl(
      transactionRunner: DriftTransactionRunner(db),
      changes: DriftBusinessActivityChangeSource(db),
      sources: [DriftLedgerBusinessActivitySource(db), amortizationSource],
      transactionQuery: _TransactionBatchQuery(db),
    );
    final page = await service.findPage(_query());
    final iterator = StreamIterator(
      amortizationSource.watchSummaries([
        BusinessActivityCandidate(
          activityKey: page.items.single.activityKey,
          displayTransactionId: page.items.single.displayTransactionId,
          activityAt: page.items.single.activityAt,
        ),
      ]),
    );

    expect(await iterator.moveNext(), isTrue);
    final initialSummary =
        iterator.current.values.single as AmortizationBusinessActivitySummary;
    expect(initialSummary.totalPeriodCount, 1);
    expect(initialSummary.currentPeriodSequence, 1);

    await (db.update(
      db.amortizationPeriods,
    )..where((row) => row.id.equals('plan-1:1'))).write(
      const AmortizationPeriodsCompanion(
        status: Value(AmortizationPeriodStatus.posted),
        transactionId: Value('recognition-tx'),
      ),
    );

    expect(await iterator.moveNext(), isTrue);
    final updatedSummary =
        iterator.current.values.single as AmortizationBusinessActivitySummary;
    expect(updatedSummary.totalPeriodCount, 1);
    expect(updatedSummary.currentPeriodSequence, null);
    expect(updatedSummary.status, AmortizationStatus.completed);
    await iterator.cancel();
  });

  test('uses business-activity indexes for bounded anchor queries', () async {
    final ownerPlan = await db.customSelect('''
EXPLAIN QUERY PLAN
SELECT anchor.id
FROM advance_cases advance_case
JOIN transactions anchor
  ON anchor.owner_type = 'orchestration.advance'
  AND anchor.owner_id = advance_case.id
WHERE anchor.parent_transaction_id IS NULL
  AND anchor.occurred_at >= 0
  AND anchor.occurred_at < 9999999999
ORDER BY anchor.occurred_at DESC, anchor.owner_id DESC
LIMIT 21
''').get();
    expect(
      ownerPlan.map((row) => row.read<String>('detail')).join('\n'),
      contains('transactions_top_level_owner_occurred_idx'),
    );

    final ledgerPlan = await db.customSelect('''
EXPLAIN QUERY PLAN
SELECT id
FROM transactions
WHERE parent_transaction_id IS NULL
  AND owner_type IS NULL
  AND owner_id IS NULL
  AND occurred_at >= 0
  AND occurred_at < 9999999999
ORDER BY occurred_at DESC, id DESC
LIMIT 21
''').get();
    expect(
      ledgerPlan.map((row) => row.read<String>('detail')).join('\n'),
      contains('transactions_top_level_occurred_idx'),
    );
  });

  test('keeps a bounded page against a large candidate set', () async {
    final start = DateTime(2026, 10);
    await db.batch((batch) {
      batch.insertAll(db.transactions, [
        for (var index = 0; index < 6000; index++)
          TransactionsCompanion.insert(
            id: 'tx-$index',
            businessPurpose: index.isEven
                ? BusinessPurpose.advance
                : BusinessPurpose.dailyExpense,
            occurredAt: start.add(Duration(minutes: index)),
            postedAt: start.add(Duration(minutes: index)),
            primaryAmountMinor: 100,
            baseAmountMinor: 100,
            sourceKind: SourceKind.manual,
            ownerType: index.isEven
                ? const Value('orchestration.advance')
                : const Value(null),
            ownerId: index.isEven
                ? Value('advance-${index ~/ 2}')
                : const Value(null),
          ),
      ]);
      batch.insertAll(db.advanceCases, [
        for (var index = 0; index < 3000; index++)
          AdvanceCasesCompanion.insert(
            id: 'advance-$index',
            scenario: AdvanceScenario.reimbursement,
            trackingMode: AdvanceTrackingMode.itemized,
          ),
      ]);
    });
    await seedBookingRates(db);
    final service = BusinessActivityQueryServiceImpl(
      transactionRunner: DriftTransactionRunner(db),
      changes: DriftBusinessActivityChangeSource(db),
      sources: [
        DriftLedgerBusinessActivitySource(db),
        AdvanceBusinessActivitySource(
          _advanceQuery(db),
          _advanceCases(db),
          _TransactionBatchQuery(db),
        ),
      ],
      transactionQuery: _TransactionBatchQuery(db),
    );

    final stopwatch = Stopwatch()..start();
    final page = await service.findPage(_query(limit: 20));
    stopwatch.stop();

    expect(page.items, hasLength(20));
    expect(page.hasMore, isTrue);
    expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
  });
}

AdvanceBusinessActivityQueryService _advanceQuery(AppDatabase db) {
  return AdvanceBusinessActivityQueryServiceImpl(
    DriftAdvanceBusinessActivitySource(db),
  );
}

AmortizationBusinessActivityQueryService _amortizationQuery(AppDatabase db) {
  return AmortizationBusinessActivityQueryServiceImpl(
    DriftAmortizationBusinessActivitySource(db),
  );
}

AdvanceCaseQueryService _advanceCases(AppDatabase db) {
  return AdvanceCaseQueryService(repository: DriftAdvanceCaseRepository(db));
}

AmortizationPlanQueryService _amortizationPlans(AppDatabase db) {
  return AmortizationPlanQueryService(DriftAmortizationRepository(db));
}

CreditBusinessActivityQueryService _creditQuery(AppDatabase db) {
  return CreditBusinessActivityQueryServiceImpl(
    source: DriftCreditBusinessActivitySource(db),
    changes: DriftInstallmentStatisticsChangeSource(db),
  );
}

InstallmentQueryService _installmentQuery(AppDatabase db) {
  final changes = DriftInstallmentStatisticsChangeSource(db);
  return InstallmentQueryServiceImpl(
    repository: DriftInstallmentRepository(db),
    progress: DriftInstallmentProgressSource(db),
    changes: changes,
  );
}

Future<Map<BusinessActivityKey, BusinessActivitySummary>> _findSummaries(
  BusinessActivitySource source,
  Iterable<BusinessActivityCandidate> anchors,
) {
  return source.findSummaries(anchors);
}

Future<Map<BusinessActivityKey, BusinessActivitySummary>> _findSummariesForKeys(
  BusinessActivitySource source,
  Set<BusinessActivityKey> keys,
) {
  return _findSummaries(source, [
    for (final key in keys)
      BusinessActivityCandidate(
        activityKey: key,
        displayTransactionId: key.id,
        activityAt: DateTime(2026, 10),
      ),
  ]);
}

final class _TransactionBatchQuery implements TransactionBatchQueryService {
  const _TransactionBatchQuery(this._db);

  final AppDatabase _db;

  @override
  Future<List<TransactionReadModel>> findTransactionsByIds(
    Set<String> ids,
  ) async {
    if (ids.isEmpty) return const [];
    final transactionRead = DriftTransactionReadRepository(
      _db,
      baseCurrency: Currency.cny,
    );
    final lineRead = DriftTransactionLineReadRepository(
      _db,
      baseCurrency: Currency.cny,
    );
    final transactions = await transactionRead.findByIds(ids);
    final parentIds = {
      for (final transaction in transactions)
        if (transaction.parentTransactionId == null) transaction.id,
    };
    final childrenByParent = await transactionRead.findChildrenByParentIds(
      parentIds,
    );
    final allTransactions = {
      for (final transaction in transactions) transaction.id: transaction,
      for (final children in childrenByParent.values)
        for (final child in children) child.id: child,
    };
    final transactionsById = {
      for (final transaction in transactions) transaction.id: transaction,
    };
    final linesByTransaction = await lineRead.findByTransactionIds(
      allTransactions.keys.toSet(),
    );

    TransactionReadModel build(
      Transaction transaction, {
      List<Transaction> childTransactions = const [],
    }) {
      final transactionWithLines = transaction.copyWith(
        lines: linesByTransaction[transaction.id] ?? const [],
      );
      final childModels = [for (final child in childTransactions) build(child)];
      final group = transaction.parentTransactionId == null
          ? TransactionGroup(
              parentTransaction: transactionWithLines,
              childTransactions: [
                for (final child in childTransactions)
                  child.copyWith(
                    lines: linesByTransaction[child.id] ?? const [],
                  ),
              ],
            )
          : null;
      return TransactionReadModel.fromTransaction(
        transaction: transactionWithLines,
        children: childModels,
        refundSummary: group?.refundSummary,
        advanceSummary: group?.advanceSummary,
      );
    }

    return [
      for (final id in ids)
        if (transactionsById[id] case final transaction?)
          build(
            transaction,
            childTransactions: childrenByParent[id] ?? const [],
          ),
    ];
  }

  @override
  Stream<List<TransactionReadModel>> watchTransactionsByIds(Set<String> ids) {
    return Stream.fromFuture(findTransactionsByIds(ids));
  }
}

BusinessActivityPageQuery _query({
  int limit = 20,
  DateTime? occurredUntil,
  BusinessActivityCursor? before,
  Set<String>? categoryAccountIds,
  Set<String>? settlementAccountIds,
  Set<String>? tagIds,
  bool untaggedOnly = false,
  String? counterpartyId,
}) {
  return BusinessActivityPageQuery(
    occurredFrom: DateTime(2026, 10),
    occurredUntil: occurredUntil ?? DateTime(2026, 11),
    before: before,
    limit: limit,
    categoryAccountIds: categoryAccountIds,
    settlementAccountIds: settlementAccountIds,
    tagIds: tagIds,
    untaggedOnly: untaggedOnly,
    counterpartyId: counterpartyId,
  );
}

Future<void> _insertTransaction(
  AppDatabase db, {
  required String id,
  required DateTime occurredAt,
  BusinessPurpose businessPurpose = BusinessPurpose.dailyExpense,
  int amountMinor = 1000,
  String? parentTransactionId,
  String? ownerType,
  String? ownerId,
  String? counterpartyId,
}) async {
  await db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          id: id,
          businessPurpose: businessPurpose,
          occurredAt: occurredAt,
          postedAt: occurredAt,
          primaryAmountMinor: amountMinor,
          baseAmountMinor: amountMinor,
          sourceKind: SourceKind.manual,
          parentTransactionId: Value(parentTransactionId),
          ownerType: Value(ownerType),
          ownerId: Value(ownerId),
          counterpartyId: Value(counterpartyId),
        ),
      );
  await seedBookingRates(db);
}

Future<void> _insertRepaymentTransaction(
  AppDatabase db, {
  required String id,
  required String repaymentId,
  required DateTime occurredAt,
}) {
  return _insertTransaction(
    db,
    id: id,
    occurredAt: occurredAt,
    businessPurpose: BusinessPurpose.debtRepayment,
    ownerType: creditRepaymentOwnerType,
    ownerId: repaymentId,
  );
}

Future<void> _insertLine(
  AppDatabase db, {
  required String id,
  required String transactionId,
  required int lineNo,
  required TransactionRole role,
  required String accountId,
  required int amountMinor,
}) {
  return db
      .into(db.transactionLines)
      .insert(
        TransactionLinesCompanion.insert(
          id: id,
          transactionId: transactionId,
          lineNo: lineNo,
          role: role,
          accountId: Value(accountId),
          amountMinor: amountMinor,
          baseAmountMinor: amountMinor,
        ),
      );
}

Future<void> _insertContract(
  AppDatabase db, {
  required String id,
  required InstallmentType type,
  required int principalMinor,
  String? sourceRefId,
}) async {
  final terms = InstallmentContractTerms.singleStage(
    id: '$id:stage:1',
    totalPeriods: 1,
    firstDate: DateTime(2026, 11),
    method: InstallmentRepaymentMethod.equalPrincipal,
    accrual: InterestAccrualMethod.monthly,
    currency: Currency.cny,
  );
  await db.transaction(() async {
    await db
        .into(db.installmentContracts)
        .insert(
          InstallmentContractsCompanion.insert(
            id: id,
            liabilityAccountId: 'credit-account',
            installmentType: type,
            sourceRefId: Value(sourceRefId),
            principalMinor: principalMinor,
            borrowingDate: DateTime(2026, 10),
            status: InstallmentContractStatus.active,
          ),
        );
    await db
        .into(db.installmentStageConfigs)
        .insert(encodeContractStage(terms.stages.single, id, 0));
  });
}

Future<void> _insertAmortizationAllocation(
  AppDatabase db, {
  required String id,
  required AmortizationSubjectType subjectType,
  required String subjectId,
  required AmortizationAllocationDimension dimension,
  required String accountId,
  required int amountMinor,
}) {
  return db
      .into(db.amortizationAllocations)
      .insert(
        AmortizationAllocationsCompanion.insert(
          id: id,
          subjectType: subjectType,
          subjectId: subjectId,
          dimension: dimension,
          lineNo: 1,
          accountId: accountId,
          amountMinor: amountMinor,
        ),
      );
}
