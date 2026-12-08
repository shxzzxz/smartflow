import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/entity/installment_contract.dart';
import 'package:smartflow/domain/credit/entity/installment_schedule.dart';
import 'package:smartflow/domain/credit/service/installment/installment_repayment_progress_service.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/domain/credit/valobj/repayment_amount_breakdown.dart';

void main() {
  const service = InstallmentRepaymentProgressService();

  test('derives period progress and remaining principal from plan facts', () {
    final contract = _contract([
      _schedule(1, status: InstallmentScheduleStatus.paid),
      _schedule(2, status: InstallmentScheduleStatus.partiallyPaid),
      _schedule(3),
    ]);

    final progress = service.project(
      installment: contract,
      allocatedByScheduleId: {
        'schedule-2': _breakdown(principal: 50, interest: 5, fee: 2),
      },
      repayments: [
        _breakdown(principal: 150, interest: 20, fee: 5, discount: 2),
      ],
    );

    expect(progress.completedPeriodCount, 1);
    expect(progress.totalPeriodCount, 3);
    expect(
      progress.remainingPrincipal,
      const Money(minorUnits: 150, currency: Currency.cny),
    );
    expect(
      progress.repaid,
      _breakdown(principal: 150, interest: 20, fee: 5, discount: 2),
    );
  });

  test(
    'counts skipped periods as completed without consuming remaining principal',
    () {
      final contract = _contract([
        _schedule(1, status: InstallmentScheduleStatus.skipped),
        _schedule(2),
      ]);

      final progress = service.project(
        installment: contract,
        allocatedByScheduleId: const {},
        repayments: const [],
      );

      expect(progress.completedPeriodCount, 1);
      expect(progress.totalPeriodCount, 2);
      expect(
        progress.remainingPrincipal,
        const Money(minorUnits: 100, currency: Currency.cny),
      );
    },
  );

  test('keeps repayment progress amounts in the contract currency', () {
    final contract = _contract([
      _schedule(1, currency: Currency.usd),
    ], currency: Currency.usd);

    final progress = service.project(
      installment: contract,
      allocatedByScheduleId: const {},
      repayments: [
        _breakdown(principal: 25, interest: 2, currency: Currency.usd),
      ],
    );

    expect(
      progress.remainingPrincipal,
      const Money(minorUnits: 100, currency: Currency.usd),
    );
    expect(
      progress.repaid.principal,
      const Money(minorUnits: 25, currency: Currency.usd),
    );
  });
}

InstallmentContract _contract(
  List<InstallmentSchedule> schedules, {
  Currency currency = Currency.cny,
}) {
  return InstallmentContract(
    id: 'installment-1',
    liabilityAccountId: 'credit-account',
    installmentType: InstallmentType.purchase,
    sourceRefId: 'purchase-transaction',
    principal: Money(minorUnits: 300, currency: currency),
    borrowingDate: DateTime(2026, 1, 1),
    status: InstallmentContractStatus.active,
    createdAt: DateTime(2026, 1, 1),
    stageTerms: InstallmentContractTerms.singleStage(
      id: 'stage-1',
      totalPeriods: schedules.length,
      firstDate: DateTime(2026, 2, 1),
      method: InstallmentRepaymentMethod.equalPrincipal,
      accrual: InterestAccrualMethod.monthly,
      currency: Currency.cny,
    ),
    schedules: schedules,
  );
}

InstallmentSchedule _schedule(
  int periodNo, {
  InstallmentScheduleStatus status = InstallmentScheduleStatus.pending,
  Currency currency = Currency.cny,
}) {
  return InstallmentSchedule(
    id: 'schedule-$periodNo',
    contractId: 'installment-1',
    periodNo: periodNo,
    expectedRepaymentDate: DateTime(2026, periodNo + 1, 1),
    expectedPrincipal: Money(minorUnits: 100, currency: currency),
    expectedInterest: Money(minorUnits: 10, currency: currency),
    expectedFee: Money.zero(currency),
    status: status,
    createdAt: DateTime(2026, 1, 1),
  );
}

RepaymentAmountBreakdown _breakdown({
  required int principal,
  int interest = 0,
  int fee = 0,
  int discount = 0,
  Currency currency = Currency.cny,
}) {
  return RepaymentAmountBreakdown(
    principal: Money(minorUnits: principal, currency: currency),
    interest: Money(minorUnits: interest, currency: currency),
    fee: Money(minorUnits: fee, currency: currency),
    discount: Money(minorUnits: discount, currency: currency),
  );
}
