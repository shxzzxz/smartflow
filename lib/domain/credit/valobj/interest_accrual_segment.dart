import '../../shared/financial_data/reference_rate.dart';
import 'package:rational/rational.dart';

import '../../../core/money/money.dart';
import 'day_count_convention.dart';
import 'installment_enums.dart';
import 'interest_rate.dart';

/// 未舍入的基础计息依据。日片段可按天切分；月、年片段记录所属完整计息单位。
class InterestAccrualSegment {
  const InterestAccrualSegment({
    required this.start,
    required this.end,
    required this.principal,
    required this.rate,
    required this.accrual,
    required this.dayCount,
    required this.exactInterestMinor,
    DateTime? unitStart,
    DateTime? unitEnd,
    this.isSettled = false,
  }) : unitStart = unitStart ?? start,
       unitEnd = unitEnd ?? end;

  final DateTime start;
  final DateTime end;

  /// 所属完整计息单位；年计息即使按月还款，仍按完整计息年校验。
  final DateTime unitStart, unitEnd;
  final Money principal;
  final InterestRate? rate;
  final InterestAccrualMethod accrual;
  final DayCountConvention dayCount;
  final Rational exactInterestMinor;

  /// 该片段利息已由提前还款结清，不再作为计划待还金额。
  final bool isSettled;

  InterestAccrualSegment withSettlement({required bool isSettled}) =>
      InterestAccrualSegment(
        start: start,
        end: end,
        unitStart: unitStart,
        unitEnd: unitEnd,
        principal: principal,
        rate: rate,
        accrual: accrual,
        dayCount: dayCount,
        exactInterestMinor: exactInterestMinor,
        isSettled: isSettled,
      );

  Rational interestWithin(DateTime from, DateTime until) {
    if (accrual != InterestAccrualMethod.daily) return exactInterestMinor;
    final days = referenceDate(end).difference(referenceDate(start)).inDays;
    final covered = referenceDate(until).difference(referenceDate(from)).inDays;
    return exactInterestMinor *
        Rational(BigInt.from(covered), BigInt.from(days));
  }
}
