import '../../helper/seed_currency_account.dart';
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/entity/bill.dart';
import 'package:smartflow/domain/credit/entity/installment_contract.dart';
import 'package:smartflow/domain/credit/entity/installment_schedule.dart';
import 'package:smartflow/domain/credit/entity/repayment.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_bill_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_installment_repository.dart';
import 'package:smartflow/infrastructure/credit/repository/drift_repayment_repository.dart';
import 'package:smartflow/infrastructure/credit/installment_statistics_change_source.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../helper/test_app_database.dart';

void main() {
  test(
    'reports only the unpaid part of a partially paid installment schedule',
    () async {
      final fixture = await _StatisticsFixture.create();
      addTearDown(fixture.close);

      final report = await fixture.nextReport();

      final contract = report.contracts.single;
      expect(
        contract.remainingPrincipal,
        const Money(minorUnits: 160000, currency: Currency.cny),
      );
      expect(
        contract.remainingInterest,
        const Money(minorUnits: 2600, currency: Currency.cny),
      );
      expect(
        contract.remainingTotal,
        const Money(minorUnits: 162750, currency: Currency.cny),
      );
      final summary = report.currencySummaries.single;
      expect(summary.currency, Currency.cny);
      expect(
        summary.remainingPrincipal,
        const Money(minorUnits: 160000, currency: Currency.cny),
      );
      expect(
        summary.remainingInterest,
        const Money(minorUnits: 2600, currency: Currency.cny),
      );
      expect(
        summary.remainingTotal,
        const Money(minorUnits: 162750, currency: Currency.cny),
      );
      expect(
        summary.overdueTotal,
        const Money(minorUnits: 60550, currency: Currency.cny),
      );

      expect(summary.monthlyCashflow.map((month) => month.month), [
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);
      expect(
        summary.monthlyCashflow.first.principal,
        const Money(minorUnits: 0, currency: Currency.cny),
      );
      expect(
        summary.monthlyCashflow.last.principal,
        const Money(minorUnits: 100000, currency: Currency.cny),
      );
      expect(
        summary.monthlyCashflow.last.interestAndFee,
        const Money(minorUnits: 2200, currency: Currency.cny),
      );
    },
  );

  test('emits a fresh report when a repayment allocation changes', () async {
    final fixture = await _StatisticsFixture.create();
    addTearDown(fixture.close);

    final initial = await fixture.nextReport();
    expect(
      initial.currencySummaries.single.remainingTotal,
      const Money(minorUnits: 162750, currency: Currency.cny),
    );

    await fixture.repayments.saveRepayment(
      _repayment(
        id: 'later-payment',
        billItemId: 'october-item',
        principalMinor: 10000,
        interestMinor: 100,
      ),
    );

    final refreshed = await fixture.nextReport();
    final summary = refreshed.currencySummaries.single;
    expect(
      summary.remainingPrincipal,
      const Money(minorUnits: 150000, currency: Currency.cny),
    );
    expect(
      summary.remainingInterest,
      const Money(minorUnits: 2500, currency: Currency.cny),
    );
    expect(
      summary.remainingTotal,
      const Money(minorUnits: 152650, currency: Currency.cny),
    );
    expect(
      summary.overdueTotal,
      const Money(minorUnits: 50450, currency: Currency.cny),
    );
  });

  test(
    'keeps installment totals and cashflows separated by currency',
    () async {
      final fixture = await _StatisticsFixture.create(includeUsd: true);
      addTearDown(fixture.close);

      final report = await fixture.nextReport();

      expect(report.currencySummaries.map((summary) => summary.currency), [
        Currency.cny,
        Currency.usd,
      ]);
      final usd = report.currencySummaries.firstWhere(
        (summary) => summary.currency == Currency.usd,
      );
      expect(
        usd.remainingPrincipal,
        const Money(minorUnits: 50000, currency: Currency.usd),
      );
      expect(
        usd.remainingTotal,
        const Money(minorUnits: 50250, currency: Currency.usd),
      );
      expect(
        usd.monthlyCashflow.last.principal,
        const Money(minorUnits: 50000, currency: Currency.usd),
      );
    },
  );
}

class _StatisticsFixture {
  _StatisticsFixture._(this.database, {required this.includeUsd})
    : installments = DriftInstallmentRepository(database),
      bills = DriftBillRepository(database),
      repayments = DriftRepaymentRepository(database);

  final AppDatabase database;
  final DriftInstallmentRepository installments;
  final DriftBillRepository bills;
  final DriftRepaymentRepository repayments;
  late final _reports =
      InstallmentStatisticsQueryImpl(
        installments: installments,
        bills: bills,
        repayments: repayments,
        changes: DriftInstallmentStatisticsChangeSource(database),
      ).watchStatistics(
        asOf: DateTime(2026, 10, 18),
        liabilityAccountIds: {
          'loan-account',
          if (includeUsd) 'usd-loan-account',
        },
      );
  late final StreamIterator<InstallmentStatisticsReadModel> _iterator =
      StreamIterator(_reports);

  final bool includeUsd;

  static Future<_StatisticsFixture> create({bool includeUsd = false}) async {
    final database = createTestDatabase();
    final fixture = _StatisticsFixture._(database, includeUsd: includeUsd);
    await fixture._seed(includeUsd: includeUsd);
    return fixture;
  }

  Future<InstallmentStatisticsReadModel> nextReport() async {
    final hasNext = await _iterator.moveNext().timeout(
      const Duration(seconds: 5),
    );
    expect(hasNext, isTrue);
    return _iterator.current;
  }

  Future<void> close() async {
    await _iterator.cancel();
    await database.close();
  }

  Future<void> _seed({required bool includeUsd}) async {
    await seedCurrencyAccount(database, 'loan-account');
    await installments.insertAggregate(
      InstallmentContract(
        id: 'contract',
        name: '消费贷',
        liabilityAccountId: 'loan-account',
        installmentType: InstallmentType.disbursement,
        principal: const Money(minorUnits: 220000, currency: Currency.cny),
        borrowingDate: DateTime(2026, 1, 1),
        status: InstallmentContractStatus.active,
        createdAt: DateTime(2026, 1, 1),
        stageTerms: InstallmentContractTerms(
          stages: [
            InstallmentContractStage(
              id: 'stage',
              terms: AmortizingStage(
                dates: IntervalRepaymentDates(
                  firstDate: DateTime(2026, 10, 10),
                  count: 2,
                ),
                method: InstallmentRepaymentMethod.interestFirst,
                fee: const Money(minorUnits: 0, currency: Currency.cny),
              ),
            ),
          ],
        ),
        schedules: [
          InstallmentSchedule(
            id: 'september',
            contractId: 'contract',
            periodNo: 1,
            expectedRepaymentDate: DateTime(2026, 9, 10),
            expectedPrincipal: const Money(
              minorUnits: 20000,
              currency: Currency.cny,
            ),
            expectedInterest: const Money(
              minorUnits: 200,
              currency: Currency.cny,
            ),
            expectedFee: const Money(minorUnits: 0, currency: Currency.cny),
            status: InstallmentScheduleStatus.paid,
            createdAt: DateTime(2026, 1, 1),
          ),
          InstallmentSchedule(
            id: 'october',
            contractId: 'contract',
            periodNo: 2,
            expectedRepaymentDate: DateTime(2026, 10, 10),
            expectedPrincipal: const Money(
              minorUnits: 100000,
              currency: Currency.cny,
            ),
            expectedInterest: const Money(
              minorUnits: 1000,
              currency: Currency.cny,
            ),
            expectedFee: const Money(minorUnits: 100, currency: Currency.cny),
            status: InstallmentScheduleStatus.partiallyPaid,
            createdAt: DateTime(2026, 1, 1),
          ),
          InstallmentSchedule(
            id: 'november',
            contractId: 'contract',
            periodNo: 3,
            expectedRepaymentDate: DateTime(2026, 11, 10),
            expectedPrincipal: const Money(
              minorUnits: 100000,
              currency: Currency.cny,
            ),
            expectedInterest: const Money(
              minorUnits: 2000,
              currency: Currency.cny,
            ),
            expectedFee: const Money(minorUnits: 200, currency: Currency.cny),
            status: InstallmentScheduleStatus.pending,
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
      ),
    );

    final bill = Bill(
      id: 'october-bill',
      accountId: 'loan-account',
      period: BillPeriod.fromDate(DateTime(2026, 10, 10)),
      status: BillStatus.billed,
      items: const [],
      createdAt: DateTime(2026, 9, 1),
      currency: Currency.cny,
    );
    await bills.saveBill(bill);
    await bills.replaceBillItems('october-bill', [
      BillItem(
        id: 'october-item',
        billId: 'october-bill',
        itemType: BillItemType.installment,
        repaymentDate: DateTime(2026, 10, 10),
        expectedPrincipal: const Money(
          minorUnits: 100000,
          currency: Currency.cny,
        ),
        expectedInterest: const Money(minorUnits: 1000, currency: Currency.cny),
        expectedFee: const Money(minorUnits: 100, currency: Currency.cny),
        status: BillItemStatus.partiallyPaid,
        contractId: 'contract',
        scheduleId: 'october',
      ),
    ]);
    await repayments.saveRepayment(
      _repayment(
        id: 'partial-payment',
        billItemId: 'october-item',
        principalMinor: 40000,
        interestMinor: 400,
        feeMinor: 100,
        discountMinor: 50,
      ),
    );
    if (!includeUsd) return;
    await database
        .into(database.accounts)
        .insert(
          AccountsCompanion.insert(
            id: 'usd-loan-account',
            name: 'USD loan',
            accountType: AccountType.liability,
            currencyCode: const Value('USD'),
          ),
        );
    await installments.insertAggregate(
      InstallmentContract(
        id: 'usd-contract',
        name: 'USD loan',
        liabilityAccountId: 'usd-loan-account',
        installmentType: InstallmentType.disbursement,
        principal: const Money(minorUnits: 50000, currency: Currency.usd),
        borrowingDate: DateTime(2026, 1, 1),
        status: InstallmentContractStatus.active,
        createdAt: DateTime(2026, 1, 1),
        stageTerms: InstallmentContractTerms(
          stages: [
            InstallmentContractStage(
              id: 'usd-stage',
              terms: AmortizingStage(
                dates: IntervalRepaymentDates(
                  firstDate: DateTime(2026, 11, 10),
                  count: 1,
                ),
                method: InstallmentRepaymentMethod.equalPrincipal,
                fee: const Money(minorUnits: 0, currency: Currency.cny),
              ),
            ),
          ],
        ),
        schedules: [
          InstallmentSchedule(
            id: 'usd-schedule',
            contractId: 'usd-contract',
            periodNo: 1,
            expectedRepaymentDate: DateTime(2026, 11, 10),
            expectedPrincipal: const Money(
              minorUnits: 50000,
              currency: Currency.usd,
            ),
            expectedInterest: const Money(
              minorUnits: 250,
              currency: Currency.usd,
            ),
            expectedFee: Money.zero(Currency.usd),
            status: InstallmentScheduleStatus.pending,
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
      ),
    );
  }
}

Repayment _repayment({
  required String id,
  required String billItemId,
  required int principalMinor,
  required int interestMinor,
  int feeMinor = 0,
  int discountMinor = 0,
}) {
  return Repayment(
    id: id,
    repaymentType: RepaymentType.bill,
    targetType: RepaymentTargetType.bill,
    targetId: 'october-bill',
    repaymentDate: DateTime(2026, 10, 12),
    items: [
      RepaymentItem(
        id: '$id-item',
        repaymentId: id,
        billItemId: billItemId,
        allocated: RepaymentAmountBreakdown(
          principal: Money(minorUnits: principalMinor, currency: Currency.cny),
          interest: Money(minorUnits: interestMinor, currency: Currency.cny),
          fee: Money(minorUnits: feeMinor, currency: Currency.cny),
          discount: Money(minorUnits: discountMinor, currency: Currency.cny),
        ),
      ),
    ],
  );
}
