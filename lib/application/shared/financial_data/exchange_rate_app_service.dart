import '../../../core/money/currency.dart';
import 'cross_rate.dart';
import 'observation.dart';
import 'parities.dart';
export 'parities.dart' show ExchangeQuote;

typedef ExchangeQuoteSnapshot = ({
  DateTime? checkedAt,
  Map<Currency, ExchangeQuote> quotes,
});

abstract interface class ExchangeQuoteStore {
  Future<ExchangeQuoteSnapshot> read();
  Stream<ExchangeQuoteSnapshot> watch();
  Future<void> merge(List<ExchangeQuote> quotes, DateTime checkedAt);
}

class ExchangeRateAppService {
  ExchangeRateAppService(this._store, this._fetch);
  final ExchangeQuoteStore _store;
  final LatestCnyParities _fetch;
  Future<void>? _active;

  Stream<ExchangeQuoteSnapshot> watchLocal() => _store.watch();

  /// A new refund needs a current observation, not a prior transaction's rate.
  Future<CrossRate?> currentBookingQuote(
    Currency original,
    Currency base,
  ) async {
    final units = {original, base}..remove(Currency.cny);
    final observations = original == base
        ? const <Currency, Observation<ExchangeQuote>>{}
        : await _fetch(units);
    return referenceRate(
      original: original,
      base: base,
      asOf: DateTime.now(),
      quotes: {
        for (final entry in observations.entries) entry.key: ?entry.value.value,
      },
    );
  }

  Future<Map<Currency, Observation<ExchangeQuote>>> latestCnyParities(
    Set<Currency> currencies,
  ) => _fetch(currencies);

  Future<Map<Currency, Observation<ExchangeQuote>>> latestCnyParitiesFrom(
    QueryTarget target,
    Set<Currency> currencies,
  ) async {
    if (target.provider == DataProvider.safe) return _fetch(currencies);
    if (target.provider != null) {
      return {for (final c in currencies) c: const Observation.unsupported()};
    }
    final snapshot = await _store.read();
    return {
      for (final c in currencies)
        c: switch (snapshot.quotes[c]) {
          final quote? => Observation.found(quote, method: ReadMethod.local),
          null => const Observation.absent(),
        },
    };
  }

  Future<void> refresh(DateTime now, {bool force = false}) =>
      _active ??= _refresh(now, force).whenComplete(() => _active = null);

  Future<void> _refresh(DateTime now, bool force) async {
    final last = (await _store.read()).checkedAt?.toLocal();
    final day = now.toLocal();
    if (!force &&
        last != null &&
        last.year == day.year &&
        last.month == day.month &&
        last.day == day.day) {
      return;
    }
    final quotes = await _fetch(
      Currency.values.where((c) => c != Currency.cny).toSet(),
    );
    if (quotes.isEmpty ||
        quotes.values.every((r) => r.status == ObservationStatus.unavailable)) {
      throw const FormatException('人民币中间价暂不可用');
    }
    await _store.merge([for (final r in quotes.values) ?r.value], now);
  }
}
