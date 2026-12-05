import '../../shared/financial_data/reference_rate.dart';
import '../../../core/error/app_exception.dart';
import 'credit_error_code.dart';

export 'in_period_repricing_policy.dart';

/// 首次日期是永久日历锚点；月底截断后不会逐次漂移。
class FloatingRateRule {
  const FloatingRateRule({
    required this.referenceRateType,
    required this.spreadBp,
    required this.firstResetDate,
    required this.firstEffectiveDate,
    this.cycleMonths = 12,
  });

  final InterestRateType referenceRateType;
  final int spreadBp;
  final DateTime firstResetDate;
  final DateTime firstEffectiveDate;
  final int cycleMonths;

  void validate() {
    if (!referenceRateType.isFloating ||
        ![3, 6, 12].contains(cycleMonths) ||
        referenceDate(
          firstEffectiveDate,
        ).isBefore(referenceDate(firstResetDate))) {
      throw BusinessException(
        CreditErrorCode.contractInvalidCommand,
        message: '重定价周期须为 3、6 或 12 个月，生效日不得早于重定价日',
      );
    }
  }

  DateTime resetDate(int index) => _advance(firstResetDate, index);
  DateTime effectiveDate(int index) => _advance(firstEffectiveDate, index);

  /// 指定重定价日及之后的首个周期；直接定位，避免反复遍历历史周期。
  int resetCycleOnOrAfter(DateTime date) {
    final from = referenceDate(date);
    final first = referenceDate(firstResetDate);
    if (!from.isAfter(first)) return 0;
    final months = (from.year - first.year) * 12 + from.month - first.month;
    var index = months ~/ cycleMonths;
    if (resetDate(index).isBefore(from)) index++;
    return index;
  }

  /// 不晚于指定生效日期的最后一个周期，早于首次生效日时返回空。
  int? effectiveCycleOnOrBefore(DateTime date) {
    final through = referenceDate(date);
    final first = referenceDate(firstEffectiveDate);
    if (through.isBefore(first)) return null;
    final months =
        (through.year - first.year) * 12 + through.month - first.month;
    var index = months ~/ cycleMonths;
    if (effectiveDate(index).isAfter(through)) index--;
    return index < 0 ? null : index;
  }

  @override
  bool operator ==(Object other) =>
      other is FloatingRateRule &&
      other.referenceRateType == referenceRateType &&
      other.spreadBp == spreadBp &&
      other.cycleMonths == cycleMonths &&
      referenceDate(other.firstResetDate) == referenceDate(firstResetDate) &&
      referenceDate(other.firstEffectiveDate) ==
          referenceDate(firstEffectiveDate);
  @override
  int get hashCode => Object.hash(
    referenceRateType,
    spreadBp,
    cycleMonths,
    referenceDate(firstResetDate),
    referenceDate(firstEffectiveDate),
  );

  DateTime _advance(DateTime anchor, int index) {
    final month = DateTime.utc(anchor.year, anchor.month + index * cycleMonths);
    final last = DateTime.utc(month.year, month.month + 1, 0).day;
    return DateTime.utc(
      month.year,
      month.month,
      anchor.day > last ? last : anchor.day,
    );
  }
}
