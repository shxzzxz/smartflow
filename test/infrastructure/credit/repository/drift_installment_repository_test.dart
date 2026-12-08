import '../../../helper/seed_currency_account.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/entity/installment_contract.dart';
import 'package:smartflow/domain/credit/entity/installment_refund_reduction.dart';
import 'package:smartflow/domain/credit/entity/installment_schedule.dart';
import 'package:smartflow/domain/credit/valobj/equal_installment_amount.dart';
import 'package:smartflow/domain/credit/valobj/credit_error_code.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/domain/credit/valobj/installment_plan_change.dart';
import 'package:smartflow/domain/credit/valobj/installment_plan_terms.dart';
import 'package:smartflow/domain/credit/valobj/repayment_dates_strategy.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:drift/drift.dart' show Value;
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_installment_repository.dart';

import '../../../helper/test_app_database.dart';

void main() {
  group('DriftInstallmentRepository', () {
    test(
      'persists default date name without changing borrowing date',
      () async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedCurrencyAccount(database, 'liability');
        await seedCurrencyAccount(database, 'credit-card');
        final repository = DriftInstallmentRepository(database);
        final contract = _contract();
        await repository.insertAggregate(contract);
        var loaded = (await repository.findContract(contract.id))!;
        expect(loaded.name, '20260101');
        loaded.reviseDetails(name: '家庭贷款');
        await repository.saveAggregate(loaded);
        loaded = (await repository.findContract(contract.id))!;
        expect(loaded.name, '家庭贷款');
        expect(loaded.borrowingDate, DateTime(2026, 1, 1));
      },
    );
    test('maps missing aggregate save to persistence conflict', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);

      await expectLater(
        () => repository.saveAggregate(_contract()),
        throwsA(
          isA<BusinessException>().having(
            (exception) => exception.code,
            'code',
            CreditErrorCode.contractPersistenceConflict.code,
          ),
        ),
      );
    });

    test('loads schedules with the contract aggregate', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);
      final contract = _contract(
        id: 'aggregate-contract',
        schedules: [_schedule('aggregate-contract', 'schedule-1')],
      );

      await repository.insertAggregate(contract);
      final loaded = (await repository.findContract(contract.id))!;

      expect(loaded.schedules, hasLength(1));
      expect(loaded.schedules.single.id, 'schedule-1');
      expect(loaded.schedules.single.contractId, loaded.id);
    });

    test('restores foreign currency across the contract aggregate', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await database
          .into(database.accounts)
          .insert(
            AccountsCompanion.insert(
              id: 'usd-liability',
              name: 'USD loan',
              accountType: AccountType.liability,
              accountSubtype: const Value(AccountSubtype.loan),
              currencyCode: const Value('USD'),
            ),
          );
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);
      final contract = InstallmentContract(
        id: 'usd-contract',
        liabilityAccountId: 'usd-liability',
        installmentType: InstallmentType.disbursement,
        principal: const Money(minorUnits: 120000, currency: Currency.usd),
        borrowingDate: DateTime(2026, 1, 1),
        status: InstallmentContractStatus.active,
        createdAt: DateTime(2026, 1, 1),
        stageTerms: InstallmentContractTerms(
          stages: [
            InstallmentContractStage(
              id: 'usd-contract:stage:1',
              terms: AmortizingStage(
                dates: IntervalRepaymentDates(
                  firstDate: DateTime(2026, 2, 1),
                  count: 2,
                  lastDate: DateTime(2026, 3, 1),
                ),
                method: InstallmentRepaymentMethod.equalInstallment,
                fee: const Money(minorUnits: 300, currency: Currency.usd),
                endPrincipal: const Money(
                  minorUnits: 100,
                  currency: Currency.usd,
                ),
                installmentAmount: const EqualInstallmentAmount.fixed(
                  Money(minorUnits: 500, currency: Currency.usd),
                ),
              ),
            ),
          ],
        ),
        schedules: [
          _schedule('usd-contract', 'usd-schedule', currency: Currency.usd),
        ],
      );

      await repository.insertAggregate(contract);
      final loaded = (await repository.findContract(contract.id))!;
      final loadedTerms =
          loaded.stageTerms.stages.single.terms as AmortizingStage;

      expect(
        loaded.principal,
        const Money(minorUnits: 120000, currency: Currency.usd),
      );
      expect(
        loadedTerms.fee,
        const Money(minorUnits: 300, currency: Currency.usd),
      );
      expect(
        loadedTerms.endPrincipal,
        const Money(minorUnits: 100, currency: Currency.usd),
      );
      expect(
        (loadedTerms.installmentAmount as FixedInstallmentAmount).amount,
        const Money(minorUnits: 500, currency: Currency.usd),
      );
      expect(
        loaded.schedules.single.expectedPrincipal,
        const Money(minorUnits: 1000, currency: Currency.usd),
      );
      expect(
        (await repository.listSchedules(
          contract.id,
        )).single.expectedFee.currency,
        Currency.usd,
      );

      final occurredAt = DateTime(2026, 3, 8, 10);
      await database
          .into(database.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'usd-refund',
              businessPurpose: BusinessPurpose.refund,
              occurredAt: occurredAt,
              postedAt: DateTime(2026, 3, 9),
              primaryAmountMinor: 60000,
              baseAmountMinor: 60000,
              sourceKind: SourceKind.manual,
            ),
          );
      await repository.save(
        InstallmentRefundReduction(
          id: 'usd-reduction',
          contractId: contract.id,
          refundTransactionId: 'usd-refund',
          principal: const Money(minorUnits: 60000, currency: Currency.usd),
          occurredAt: occurredAt,
          createdAt: occurredAt,
        ),
      );

      final reduction = (await repository.listByContract(contract.id)).single;
      final byTransaction = (await repository.findByRefundTransaction(
        'usd-refund',
      ))!;
      expect(
        reduction.principal,
        const Money(minorUnits: 60000, currency: Currency.usd),
      );
      expect(byTransaction.principal.currency, Currency.usd);
      await (database.delete(
        database.accounts,
      )..where((a) => a.id.equals('usd-liability'))).go();
      await expectLater(repository.findContract(contract.id), throwsStateError);
      await expectLater(
        repository.listSchedules(contract.id),
        throwsStateError,
      );
      await expectLater(
        repository.listByContract(contract.id),
        throwsStateError,
      );
      await database.delete(database.installmentContracts).go();
      await expectLater(
        repository.listSchedules(contract.id),
        throwsStateError,
      );
      expect(await repository.listSchedules('missing'), isEmpty);

      expect(byTransaction.occurredAt, occurredAt);
    });

    test(
      'rolls back contract and schedules when aggregate save fails',
      () async {
        final database = createTestDatabase();
        addTearDown(database.close);
        await seedCurrencyAccount(database, 'liability');
        await seedCurrencyAccount(database, 'credit-card');
        final repository = DriftInstallmentRepository(database);
        final target = _contract(
          id: 'target',
          schedules: [_schedule('target', 'original-schedule')],
        );
        final other = _contract(
          id: 'other',
          schedules: [_schedule('other', 'colliding-schedule')],
        );
        await repository.insertAggregate(target);
        await repository.insertAggregate(other);
        final loaded = (await repository.findContract(target.id))!;
        loaded.reviseDetails(name: 'changed');
        final changedTerms = InstallmentContractTerms.singleStage(
          id: 'target:stage:1',
          totalPeriods: 2,
          firstDate: DateTime(2026, 2, 1),
          lastDate: DateTime(2026, 3, 1),
          method: InstallmentRepaymentMethod.equalPrincipal,
          accrual: InterestAccrualMethod.monthly,
          feeMinor: 100,
          currency: Currency.cny,
        );
        loaded.applyPlanChange(
          InstallmentPlanChangeSet(
            context: InstallmentPlanContext.fromContract(contract: loaded),
            terms: changedTerms,
            rows: [
              InstallmentPlanRow(
                id: null,
                stageId: 'target:stage:1',
                periodNo: 1,
                date: DateTime(2026, 2, 1),
                principal: const Money(
                  minorUnits: 1000,
                  currency: Currency.cny,
                ),
                interest: Money.zero(Currency.cny),
                fee: Money.zero(Currency.cny),
                status: InstallmentScheduleStatus.pending,
              ),
            ],
          ),
          newId: () => 'colliding-schedule',
          createdAt: DateTime(2026, 1, 2),
        );

        await expectLater(
          repository.saveAggregate(loaded),
          throwsA(isA<Exception>()),
        );

        final restored = (await repository.findContract(target.id))!;
        expect(restored.name, '20260101');
        expect(restored.stageTerms.totalFeeMinor, 0);
        expect(restored.schedules.single.id, 'original-schedule');
        expect(
          restored.schedules.single.expectedPrincipal,
          const Money(minorUnits: 1000, currency: Currency.cny),
        );
      },
    );

    test('persists purchase source and transaction reference', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);
      final contract = InstallmentContract(
        id: 'purchase-contract',
        liabilityAccountId: 'credit-card',
        installmentType: InstallmentType.purchase,
        sourceRefId: 'purchase-transaction',
        principal: const Money(minorUnits: 120000, currency: Currency.cny),
        borrowingDate: DateTime(2026, 1, 1),
        status: InstallmentContractStatus.active,
        createdAt: DateTime(2026, 1, 1),
        stageTerms: InstallmentContractTerms.singleStage(
          id: 'purchase-contract:stage:1',
          totalPeriods: 12,
          firstDate: DateTime(2026, 2, 1),
          method: InstallmentRepaymentMethod.equalPrincipal,
          accrual: InterestAccrualMethod.monthly,
          feeMinor: 0,
          currency: Currency.cny,
        ),
      );

      await repository.insertAggregate(contract);
      final loaded = (await repository.findContract(contract.id))!;

      expect(loaded.installmentType, InstallmentType.purchase);
      expect(loaded.sourceRefId, 'purchase-transaction');
    });

    test('persists a borrowing transaction linked after creation', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);
      final contract = _contract(id: 'recorded-contract');

      await repository.insertAggregate(contract);
      final loaded = (await repository.findContract(contract.id))!;
      expect(loaded.sourceRefId, isNull);

      loaded.attachDisbursementTransaction('borrowing-transaction');
      await repository.saveAggregate(loaded);

      final persisted = (await repository.findContract(contract.id))!;
      expect(persisted.sourceRefId, 'borrowing-transaction');
      expect(
        await repository.findContractByDisbursementTransaction(
          'borrowing-transaction',
        ),
        isNotNull,
      );
    });

    test('rejects a second contract for the same typed source fact', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);

      await repository.insertAggregate(
        _purchaseContract('first', 'shared-source'),
      );
      await expectLater(
        repository.insertAggregate(
          _purchaseContract('second', 'shared-source'),
        ),
        throwsA(anything),
      );
    });

    test('reads refund reductions with the refund business time', () async {
      final database = createTestDatabase();
      addTearDown(database.close);
      await seedCurrencyAccount(database, 'liability');
      await seedCurrencyAccount(database, 'credit-card');
      final repository = DriftInstallmentRepository(database);
      final contract = InstallmentContract(
        id: 'purchase-contract',
        liabilityAccountId: 'credit-card',
        installmentType: InstallmentType.purchase,
        sourceRefId: 'purchase-transaction',
        principal: const Money(minorUnits: 120000, currency: Currency.cny),
        borrowingDate: DateTime(2026, 1, 1),
        status: InstallmentContractStatus.active,
        createdAt: DateTime(2026, 1, 1),
        stageTerms: InstallmentContractTerms.singleStage(
          id: 'purchase-contract:stage:1',
          totalPeriods: 12,
          firstDate: DateTime(2026, 2, 1),
          method: InstallmentRepaymentMethod.equalPrincipal,
          accrual: InterestAccrualMethod.monthly,
          feeMinor: 0,
          currency: Currency.cny,
        ),
      );
      await repository.insertAggregate(contract);
      await database
          .into(database.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: 'refund',
              businessPurpose: BusinessPurpose.refund,
              occurredAt: DateTime(2026, 3, 8, 10),
              postedAt: DateTime(2026, 3, 9),
              primaryAmountMinor: 60000,
              baseAmountMinor: 60000,
              sourceKind: SourceKind.manual,
            ),
          );
      await repository.save(
        InstallmentRefundReduction(
          id: 'reduction',
          contractId: contract.id,
          refundTransactionId: 'refund',
          principal: const Money(minorUnits: 60000, currency: Currency.cny),
          occurredAt: DateTime(2026, 3, 8, 10),
          createdAt: DateTime(2026, 3, 8, 10),
        ),
      );

      final reductions = await repository.listByContract(contract.id);

      expect(
        reductions.single.principal,
        const Money(minorUnits: 60000, currency: Currency.cny),
      );
      expect(reductions.single.occurredAt, DateTime(2026, 3, 8, 10));
    });
  });
}

InstallmentContract _contract({
  String id = 'missing-contract',
  List<InstallmentSchedule> schedules = const [],
}) {
  return InstallmentContract(
    id: id,
    liabilityAccountId: 'liability',
    installmentType: InstallmentType.disbursement,
    principal: const Money(minorUnits: 1000, currency: Currency.cny),
    borrowingDate: DateTime(2026, 1, 1),
    status: InstallmentContractStatus.active,
    createdAt: DateTime(2026, 1, 1),
    schedules: schedules,
    stageTerms: InstallmentContractTerms.singleStage(
      id: '$id:stage:1',
      totalPeriods: 2,
      firstDate: DateTime(2026, 2, 1),
      lastDate: DateTime(2026, 3, 1),
      method: InstallmentRepaymentMethod.equalPrincipal,
      accrual: InterestAccrualMethod.monthly,
      feeMinor: 0,
      currency: Currency.cny,
    ),
  );
}

InstallmentSchedule _schedule(
  String contractId,
  String id, {
  Currency currency = Currency.cny,
}) {
  return InstallmentSchedule(
    id: id,
    contractId: contractId,
    periodNo: 1,
    expectedRepaymentDate: DateTime(2026, 2, 1),
    expectedPrincipal: Money(minorUnits: 1000, currency: currency),
    expectedInterest: Money.zero(currency),
    expectedFee: Money.zero(currency),
    status: InstallmentScheduleStatus.pending,
    createdAt: DateTime(2026, 1, 1),
  );
}

InstallmentContract _purchaseContract(String id, String sourceRefId) {
  return InstallmentContract(
    id: id,
    liabilityAccountId: 'credit-card',
    installmentType: InstallmentType.purchase,
    sourceRefId: sourceRefId,
    principal: const Money(minorUnits: 120000, currency: Currency.cny),
    borrowingDate: DateTime(2026, 1, 1),
    status: InstallmentContractStatus.active,
    createdAt: DateTime(2026, 1, 1),
    stageTerms: InstallmentContractTerms.singleStage(
      id: '$id:stage:1',
      totalPeriods: 1,
      firstDate: DateTime(2026, 2, 1),
      method: InstallmentRepaymentMethod.equalPrincipal,
      accrual: InterestAccrualMethod.monthly,
      feeMinor: 0,
      currency: Currency.cny,
    ),
  );
}
