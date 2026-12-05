import 'observation.dart';
import 'parities.dart';
import '../../../domain/shared/financial_data/quote_currency.dart';
import 'query_budget.dart';

class ParityQueries {
  ParityQueries(this._safe, {DateTime Function()? now})
    : _now = now ?? DateTime.now;
  final ParitySource _safe;
  final DateTime Function() _now;
  Future<Map<QuoteCurrency, Observation<ExchangeQuote>>> latestCnyParities(
    Set<QuoteCurrency> currencies,
  ) => financialQuery(() async {
    final local = _now().toUtc().add(const Duration(hours: 8));
    final end = DateTime.utc(local.year, local.month, local.day);
    final result = <QuoteCurrency, Observation<ExchangeQuote>>{
      for (final c in currencies) c: const Observation.unavailable(),
    };
    // CNY is the denominator, not a published foreign-currency quotation.
    if (currencies.contains(QuoteCurrency.cny)) {
      result[QuoteCurrency.cny] = const Observation.absent();
    }
    final missing = currencies.difference({QuoteCurrency.cny});
    if (currencies.isEmpty) return result;
    try {
      var through = end;
      // Prefer the small current publication window. An empty bounded search
      // cannot establish that this currency never had a published parity.
      for (final days in [14, 365]) {
        if (missing.isEmpty) break;
        final from = through.subtract(Duration(days: days));
        final rows = await _safe.fetch(from: from, through: through);
        final latest = <QuoteCurrency, ParityRow>{};
        for (final row in rows) {
          final c = QuoteCurrency.parse(row.currency);
          if (!missing.contains(c)) continue;
          final previous = latest[c];
          if (previous == null || row.date.isAfter(previous.date)) {
            latest[c] = row;
          }
        }
        for (final entry in latest.entries) {
          final c = entry.key, row = entry.value;
          missing.remove(c);
          if (row.cnyPerUnit case final rate?) {
            result[c] = Observation.found((
              currency: c,
              date: row.date,
              cnyPerUnit: rate,
              source: _safe.provider,
            ));
          }
        }
        through = from.subtract(const Duration(days: 1));
      }
    } on Exception {
      // Keep any independent currencies already confirmed in a newer window.
      return result;
    }
    return result;
  });
}
