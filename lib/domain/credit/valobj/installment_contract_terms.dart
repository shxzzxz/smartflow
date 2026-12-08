import 'package:smartflow/core/money/currency.dart';
import '../../shared/financial_data/reference_rate.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/money/money.dart';
import '../../../core/money/rounding_mode.dart';
import 'credit_error_code.dart';
import 'day_count_convention.dart';
import 'equal_installment_amount.dart';
import 'installment_enums.dart';
import 'installment_plan_terms.dart';
import 'interest_rate.dart';
import 'repayment_dates_strategy.dart';

/// 阶段身份与条款分开：规则修改后仍可识别原有计划所属的阶段。
class InstallmentContractStage {
  const InstallmentContractStage({required this.id, required this.terms});
  final String id;
  final InstallmentStage terms;
}

class InstallmentContractTerms {
  InstallmentContractTerms({
    required List<InstallmentContractStage> stages,
    this.dayCount = DayCountConvention.thirty360,
    this.rounding = RoundingMode.halfUp,
  }) : stages = List.unmodifiable(stages);

  final List<InstallmentContractStage> stages;
  final DayCountConvention dayCount;
  final RoundingMode rounding;

  bool hasSameLayout(InstallmentContractTerms other) {
    if (stages.length != other.stages.length) return false;
    for (var i = 0; i < stages.length; i++) {
      final left = stages[i], right = other.stages[i];
      if (left.id != right.id ||
          left.terms.runtimeType != right.terms.runtimeType) {
        return false;
      }
      if (left.terms is AmortizingStage &&
          (left.terms as AmortizingStage).dates.getDates().length !=
              (right.terms as AmortizingStage).dates.getDates().length) {
        return false;
      }
    }
    return true;
  }

  bool get isCustom => repayments.any(
    (stage) => stage.method == InstallmentRepaymentMethod.custom,
  );

  InstallmentPlanTerms planTerms(Money principal, DateTime borrowingDate) =>
      InstallmentPlanTerms(
        principal: principal,
        borrowingDate: borrowingDate,
        stages: [
          for (final stage in stages)
            switch (stage.terms) {
              DefermentStage() => stage.terms,
              AmortizingStage(
                :final dates,
                :final method,
                :final accrualStartDate,
                :final rate,
                :final floatingRate,
                :final inPeriodRepricingPolicy,
                :final tailDifference,
                :final accrual,
                :final endPrincipal,
                :final fee,
                :final installmentAmount,
              ) =>
                AmortizingStage(
                  dates: dates,
                  method: method,
                  accrualStartDate: accrualStartDate,
                  rate: rate,
                  floatingRate: floatingRate,
                  inPeriodRepricingPolicy: inPeriodRepricingPolicy,
                  tailDifference: tailDifference,
                  accrual: accrual,
                  endPrincipal: endPrincipal == null
                      ? null
                      : Money(
                          minorUnits: endPrincipal.minorUnits,
                          currency: principal.currency,
                        ),
                  fee: Money(
                    minorUnits: fee.minorUnits,
                    currency: principal.currency,
                  ),
                  installmentAmount: switch (installmentAmount) {
                    FixedInstallmentAmount(:final amount) =>
                      EqualInstallmentAmount.fixed(
                        Money(
                          minorUnits: amount.minorUnits,
                          currency: principal.currency,
                        ),
                      ),
                    _ => installmentAmount,
                  },
                ),
            },
        ],
        dayCount: dayCount,
        rounding: rounding,
      );

  void validate() {
    if (isCustom &&
        stages.any(
          (stage) =>
              stage.terms is! AmortizingStage ||
              (stage.terms as AmortizingStage).method !=
                  InstallmentRepaymentMethod.custom,
        )) {
      _invalid('自定义合同只能包含自定义阶段');
    }
    if (!DayCountConvention.values.contains(dayCount)) {
      _invalid('不支持的利率换算标准天数');
    }
    final ids = <String>{};
    DateTime? previousDate;
    for (final stage in stages) {
      if (stage.terms case final AmortizingStage repayment) {
        repayment.validateFloatingRate();
      }
      if (stage.id.isEmpty || !ids.add(stage.id)) _invalid('阶段标识必须唯一');
      if (stage.terms case DefermentStage(:final until)) {
        if (previousDate != null && !until.isAfter(previousDate)) {
          _invalid('阶段日期必须递增');
        }
        previousDate = until;
      }
      if (stage.terms case AmortizingStage(
        :final dates,
        :final method,
        :final fee,
        :final rate,
        :final endPrincipal,
        :final installmentAmount,
      )) {
        if (dates is! IntervalRepaymentDates) {
          _invalid('合同条款使用首期日期、期数与间隔；单期日期调整请编辑还款计划');
        }
        if (dates.count <= 0 || dates.intervalMonths <= 0) {
          _invalid('期数与间隔月数必须为正整数');
        }
        if (dates.lastDate != null &&
            dates.lastDate!.isBefore(dates.firstDate)) {
          _invalid('阶段结束日不得早于首期还款日');
        }
        if (fee.minorUnits < 0 ||
            (rate?.ppm ?? 0) < 0 ||
            (endPrincipal?.minorUnits ?? 0) < 0) {
          _invalid('利率、手续费与期末本金不得为负');
        }
        final values = dates.getDates();
        for (final date in values) {
          if (previousDate != null && !date.isAfter(previousDate)) {
            _invalid('阶段日期必须递增');
          }
          previousDate = date;
        }
        if (values.isEmpty) _invalid('还款阶段至少需要一期');
        if (method == InstallmentRepaymentMethod.flatFee &&
            (values.length != 1 || rate != null)) {
          _invalid('一次性手续费阶段只允许一次还款且不另计利息');
        }
        if (installmentAmount case FixedInstallmentAmount(:final amount)) {
          if (method != InstallmentRepaymentMethod.equalInstallment ||
              amount.minorUnits <= 0) {
            _invalid('指定固定额必须为正且仅用于等额本息');
          }
        }
      }
    }
    if (!stages.any((s) => s.terms is AmortizingStage)) {
      _invalid('至少需要一个还款阶段');
    }
  }

  List<AmortizingStage> get repayments =>
      stages.map((s) => s.terms).whereType<AmortizingStage>().toList();

  /// 所属阶段实际计息日期，返回起始包含、结束不包含的范围。
  ({DateTime start, DateTime end}) repaymentRange(
    String stageId,
    DateTime borrowingDate,
  ) {
    var previous = referenceDate(borrowingDate);
    for (final stage in stages) {
      switch (stage.terms) {
        case DefermentStage(:final until):
          previous = referenceDate(until);
        case final AmortizingStage repayment:
          final end = referenceDate(repayment.dates.getDates().last);
          if (stage.id == stageId) {
            return (
              start: referenceDate(
                repayment.accrualStartDate ?? previous,
              ).add(const Duration(days: 1)),
              end: end.add(const Duration(days: 1)),
            );
          }
          previous = end;
      }
    }
    _invalid('重定价所属还款阶段不存在');
  }

  int get totalPeriods =>
      repayments.fold(0, (n, s) => n + s.dates.getDates().length);
  DateTime get firstDate => repayments.first.dates.getDates().first;
  DateTime get lastDate => repayments.last.dates.getDates().last;
  int get totalFeeMinor => repayments.fold(0, (n, s) => n + s.fee.minorUnits);

  factory InstallmentContractTerms.singleStage({
    required Currency currency,
    String id = 'stage-1',
    required int totalPeriods,
    required DateTime firstDate,
    DateTime? lastDate,
    required InstallmentRepaymentMethod method,
    required InterestAccrualMethod accrual,
    InterestRatePeriod? ratePeriod,
    int? ratePpm,
    int feeMinor = 0,
    int? fixedAmountMinor,
  }) {
    if ((ratePeriod == null) != (ratePpm == null)) _invalid('利率单位与数值必须同时设置');
    return InstallmentContractTerms(
      stages: [
        InstallmentContractStage(
          id: id,
          terms: AmortizingStage(
            dates: IntervalRepaymentDates(
              firstDate: firstDate,
              lastDate: lastDate,
              count: totalPeriods,
            ),
            method: method,
            accrual: accrual,
            rate: InterestRate.maybe(ratePeriod, ratePpm),
            fee: Money(minorUnits: feeMinor, currency: currency),
            installmentAmount: fixedAmountMinor != null
                ? EqualInstallmentAmount.fixed(
                    Money(minorUnits: fixedAmountMinor, currency: currency),
                  )
                : const EqualInstallmentAmount.actualRate(),
          ),
        ),
      ],
    );
  }

  static Never _invalid(String message) => throw BusinessException(
    CreditErrorCode.contractInvalidCommand,
    message: message,
  );
}
