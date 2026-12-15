import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/credit/valobj/installment_contract_terms.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/feature/account/presentation/account_credit_summary_presentation.dart';
import 'package:smartflow/shared/account_profile/account_profile_kind.dart';

void main() {
  group('billAccountCreditSummary', () {
    test('uses warning for billed bills and danger when overdue', () {
      final billed = billAccountCreditSummary(_bill());
      final overdue = billAccountCreditSummary(_bill(overdueItemCount: 2));

      expect(billed.title, '2026年07月');
      expect(billed.status.label, '已出账');
      expect(billed.status.tone, AppStatusTone.warning);
      expect(billed.supportingTexts.map((item) => item.text), [
        '还款 07-25',
        '12 条明细',
      ]);

      expect(overdue.status.label, '已逾期');
      expect(overdue.status.tone, AppStatusTone.danger);
      expect(overdue.supportingTexts.last.text, '2 条逾期');
      expect(overdue.supportingTexts.last.tone, AppStatusTone.danger);
    });

    test('uses primary for open bills and success for settled bills', () {
      expect(
        billAccountCreditSummary(_bill(status: BillStatus.open)).status.tone,
        AppStatusTone.primary,
      );
      expect(
        billAccountCreditSummary(_bill(status: BillStatus.settled)).status.tone,
        AppStatusTone.success,
      );
    });

    test('uses remaining total for bills', () {
      final billed = billAccountCreditSummary(
        _bill(
          pendingTotal: const Money(minorUnits: 1500, currency: Currency.cny),
        ),
      );
      final settled = billAccountCreditSummary(
        _bill(
          status: BillStatus.settled,
          pendingTotal: Money.zero(Currency.cny),
        ),
      );

      expect(
        billed.amount,
        const Money(minorUnits: 1500, currency: Currency.cny),
      );
      expect(billed.amountLabel, isNull);
      expect(settled.amount, Money.zero(Currency.cny));
      expect(settled.amountLabel, isNull);
    });
  });

  group('installmentAccountCreditSummary', () {
    test('uses the installment name and exposes supporting information', () {
      final presentation = installmentAccountCreditSummary(
        _contract(),
        accountKind: AccountProfileKind.credit,
      );

      expect(presentation.title, '家庭贷款');
      expect(presentation.amount.minorUnits, 1200000);
      expect(presentation.supportingTexts.map((item) => item.text), [
        '现金分期',
        '12 期',
        '等额本息',
      ]);
      expect(presentation.status.label, '进行中');
      expect(presentation.status.tone, AppStatusTone.primary);
    });

    test('uses loan label and success for a settled loan contract', () {
      final presentation = installmentAccountCreditSummary(
        _contract(status: InstallmentContractStatus.settled),
        accountKind: AccountProfileKind.loan,
      );

      expect(presentation.supportingTexts.first.text, '贷款分期');
      expect(presentation.status.label, '已结清');
      expect(presentation.status.tone, AppStatusTone.success);
    });
  });
}

BillSummaryReadModel _bill({
  BillStatus status = BillStatus.billed,
  int overdueItemCount = 0,
  Money? pendingTotal,
}) {
  return BillSummaryReadModel(
    id: 'bill',
    accountId: 'account',
    period: BillPeriod(year: 2026, month: 7),
    status: status,
    windowRepaymentDate: DateTime(2026, 7, 25),
    expectedPrincipal: Money.zero(Currency.cny),
    expectedInterest: Money.zero(Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    pendingPrincipal: const Money(minorUnits: 320000, currency: Currency.cny),
    pendingTotal: pendingTotal,
    itemCount: 12,
    overdueItemCount: overdueItemCount,
  );
}

InstallmentDTO _contract({
  InstallmentContractStatus status = InstallmentContractStatus.active,
}) {
  return InstallmentDTO(
    id: 'contract',
    name: '家庭贷款',
    liabilityAccountId: 'account',
    installmentType: InstallmentType.disbursement,
    principal: const Money(minorUnits: 1200000, currency: Currency.cny),
    borrowingDate: DateTime(2026, 5, 10),
    status: status,
    createdAt: DateTime(2026, 5, 10),
    repaymentProgress: const InstallmentRepaymentProgressDTO(
      completedPeriodCount: 2,
      totalPeriodCount: 12,
      remainingPrincipal: Money(minorUnits: 1000000, currency: Currency.cny),
      repaid: RepaymentAmountBreakdown(
        principal: Money(minorUnits: 0, currency: Currency.cny),
        interest: Money(minorUnits: 0, currency: Currency.cny),
        fee: Money(minorUnits: 0, currency: Currency.cny),
        discount: Money(minorUnits: 0, currency: Currency.cny),
      ),
    ),
    stageTerms: InstallmentContractTerms.singleStage(
      id: 'contract:stage:1',
      totalPeriods: 12,
      firstDate: DateTime(2026, 6, 10),
      lastDate: DateTime(2027, 5, 10),
      method: InstallmentRepaymentMethod.equalInstallment,
      accrual: InterestAccrualMethod.monthly,
      feeMinor: 0,
      currency: Currency.cny,
    ),
  );
}
