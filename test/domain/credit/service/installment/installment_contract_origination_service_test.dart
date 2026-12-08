import 'package:smartflow/core/money/currency.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/credit/entity/bill.dart';
import 'package:smartflow/domain/credit/service/installment/installment_contract_origination_service.dart';
import 'package:smartflow/domain/credit/valobj/bill_enums.dart';
import 'package:smartflow/domain/credit/valobj/bill_period.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:smartflow/domain/credit/valobj/installment_enums.dart';

void main() {
  test('cash installments accept a product and retain configured dates', () {
    var scheduleId = 0;
    final result = const InstallmentContractOriginationService()
        .originateDisbursement(
          contractId: 'cash-contract',
          liabilityAccountId: 'credit',
          terms: InstallmentOriginationTerms(
            principal: const Money(minorUnits: 10000, currency: Currency.cny),
            borrowingDate: DateTime(2026, 1, 1),
            stageTerms: InstallmentContractTerms.singleStage(
              id: 'stage',
              totalPeriods: 2,
              firstDate: DateTime(2026, 2, 1),
              lastDate: DateTime(2026, 3, 1),
              method: InstallmentRepaymentMethod.equalPrincipal,
              accrual: InterestAccrualMethod.monthly,
              feeMinor: 0,
              currency: Currency.cny,
            ),
          ),
          createdAt: DateTime(2026),
          newScheduleId: () => 'schedule-${++scheduleId}',
        );
    expect(result.schedules.first.expectedRepaymentDate, DateTime(2026, 2, 1));
    expect(result.schedules.last.expectedRepaymentDate, DateTime(2026, 3, 1));
  });
  test(
    'disbursement and bill conversion share contract schedule origination',
    () {
      const service = InstallmentContractOriginationService();
      var scheduleId = 0;
      String nextScheduleId() => 'schedule-${++scheduleId}';
      final terms = InstallmentOriginationTerms(
        name: ' 家庭贷款 ',
        principal: const Money(minorUnits: 10000, currency: Currency.cny),
        borrowingDate: _borrowingDate,
        stageTerms: InstallmentContractTerms.singleStage(
          id: 'stage-1',
          totalPeriods: 2,
          firstDate: _firstDate,
          lastDate: _lastDate,
          method: InstallmentRepaymentMethod.equalPrincipal,
          accrual: InterestAccrualMethod.monthly,
          feeMinor: 200,
          currency: Currency.cny,
        ),
      );

      final disbursement = service.originateDisbursement(
        contractId: 'disbursement',
        liabilityAccountId: 'loan',
        disbursementTransactionId: 'borrowing',
        terms: terms,
        createdAt: _createdAt,
        newScheduleId: nextScheduleId,
      );
      final conversion = service.originateBillConversion(
        name: ' 账单分期 ',
        contractId: 'conversion',
        bill: _bill(),
        sourceRepaymentId: 'repayment',
        principal: const Money(minorUnits: 10000, currency: Currency.cny),
        borrowingDate: _borrowingDate,
        stageTerms: terms.stageTerms,
        createdAt: _createdAt,
        newScheduleId: nextScheduleId,
      );

      for (final result in [disbursement, conversion]) {
        expect(result.contract.repricingConfigurations, isEmpty);
        expect(result.schedules, hasLength(2));
        expect(
          result.schedules.fold<int>(
            0,
            (sum, schedule) => sum + schedule.expectedPrincipal.minorUnits,
          ),
          10000,
        );
        expect(
          result.schedules.fold<int>(
            0,
            (sum, schedule) => sum + schedule.expectedFee.minorUnits,
          ),
          200,
        );
      }
      expect(
        disbursement.contract.installmentType,
        InstallmentType.disbursement,
      );
      expect(
        conversion.contract.installmentType,
        InstallmentType.billConversion,
      );
      expect(conversion.contract.sourceRefId, 'repayment');
      expect(disbursement.contract.name, '家庭贷款');
      expect(conversion.contract.name, '账单分期');
    },
  );
}

final _borrowingDate = DateTime(2026, 1, 1);
final _firstDate = DateTime(2026, 2, 1);
final _lastDate = DateTime(2026, 3, 1);
final _createdAt = DateTime(2026, 1, 1);

Bill _bill() {
  return Bill(
    id: 'bill',
    accountId: 'credit',
    period: BillPeriod(year: 2026, month: 1),
    status: BillStatus.billed,
    items: const [],
    currency: Currency.cny,
  );
}
