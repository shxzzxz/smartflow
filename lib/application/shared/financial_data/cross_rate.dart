import 'package:rational/rational.dart';
import '../../../core/money/currency.dart';
import 'parities.dart';

typedef CrossRate = ({
  Rational rate,
  DateTime? originalDate,
  DateTime? baseDate,
});

CrossRate? referenceRate({
  required Currency original,
  required Currency base,
  required DateTime asOf,
  required Map<Currency, ExchangeQuote> quotes,
}) {
  if (original == base) {
    return (rate: Rational.one, originalDate: null, baseDate: null);
  }
  final until = DateTime(asOf.year, asOf.month, asOf.day + 1);
  ({Rational rate, DateTime? date})? leg(Currency unit) {
    if (unit == Currency.cny) return (rate: Rational.one, date: null);
    final q = quotes[unit];
    if (q == null ||
        q.currency != unit ||
        q.cnyPerUnit.signum <= 0 ||
        !DateTime(q.date.year, q.date.month, q.date.day).isBefore(until)) {
      return null;
    }
    return (rate: q.cnyPerUnit, date: q.date);
  }

  final a = leg(original), b = leg(base);
  return a == null || b == null
      ? null
      : (rate: a.rate / b.rate, originalDate: a.date, baseDate: b.date);
}
