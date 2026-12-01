import 'package:decimal/decimal.dart';
import '../../core/money/money.dart';
import 'investment_service.dart';
import 'quote_query.dart';

QuoteInstrument? _instrument(InvestmentProduct p, InvestmentVenue venue) {
  if (!RegExp(r'^\d{6}$').hasMatch(p.code)) return null;
  final market = switch (venue) {
    InvestmentVenue.mainland => p.market,
    InvestmentVenue.exchange when p.code.startsWith('5') => 'sh',
    InvestmentVenue.exchange
        when p.code.startsWith('15') || p.code.startsWith('16') =>
      'sz',
    InvestmentVenue.fund => 'fund',
    _ => null,
  };
  if (market == null || !{'sh', 'sz', 'fund'}.contains(market)) return null;
  return (market: market, code: p.code);
}

Map<HoldingKey, QuoteInstrument?> heldInstruments(
  InvestmentAccountData data, [
  HoldingKey? only,
]) => {
  for (final entry in data.portfolio.holdings.entries)
    if (only == null ? data.portfolio.isCurrent(entry.key) : entry.key == only)
      entry.key: _instrument(
        data.products[entry.key.product]!,
        entry.key.venue,
      ),
};
typedef PricedHolding = ({
  HoldingKey key,
  Holding holding,
  InvestmentProduct product,
  InvestmentQuote? quote,
  Money? value,
});

PricedHolding priceHolding(
  HoldingKey key,
  Holding holding,
  InvestmentProduct product, [
  InvestmentQuote? quote,
]) => (
  key: key,
  holding: holding,
  product: product,
  quote: quote,
  value: holding.quantity == 0
      ? Money.zero()
      : quote == null
      ? null
      : Money.fromMajor(
          (quote.price * Decimal.fromInt(holding.quantity).shift(-6)).round(
            scale: 2,
          ),
        ),
);

extension HoldingReturns on PricedHolding {
  Money? get holdingGain =>
      value == null ? null : value! - Money(minorUnits: holding.cost);
}

typedef InvestmentBookAmounts = ({Money cash, Money cost});

extension InvestmentBookBalance on InvestmentAccountData {
  InvestmentBookAmounts get bookAmounts {
    final cost = Money(minorUnits: portfolio.cost);
    return (cash: Money(minorUnits: balance) - cost, cost: cost);
  }
}

class HoldingValuation {
  const HoldingValuation(this.rows, this.cash, this.total, this.missing);
  final List<PricedHolding> rows;
  final Money cash;
  final Money? total;
  final int missing;
  factory HoldingValuation.calculate(
    InvestmentAccountData data,
    Map<QuoteInstrument, InvestmentQuote?> quotes, {
    HoldingKey? only,
  }) {
    final cash = data.bookAmounts.cash;
    var total = cash;
    var missing = 0;
    final rows = <PricedHolding>[];
    for (final entry in heldInstruments(data, only).entries) {
      final row = priceHolding(
        entry.key,
        data.portfolio.holdings[entry.key]!,
        data.products[entry.key.product]!,
        quotes[entry.value],
      );
      final value = row.value;
      if (value == null) {
        missing++;
      } else {
        total += value;
      }
      rows.add(row);
    }
    return HoldingValuation(
      List.unmodifiable(rows),
      cash,
      only == null && missing == 0 ? total : null,
      missing,
    );
  }
}

typedef ValuationResult = ({HoldingValuation valuation, bool failed});

class InvestmentValuations {
  const InvestmentValuations(this._quotes, this._load);
  final QuoteQuery _quotes;
  final Future<InvestmentAccountData> Function(String) _load;

  HoldingValuation snapshot(InvestmentAccountData data, [HoldingKey? only]) =>
      HoldingValuation.calculate(data, {
        for (final i in heldInstruments(data, only).values.nonNulls.toSet())
          i: _quotes.cached(i),
      }, only: only);

  Stream<ValuationResult> getAccountValuation(
    String accountId, {
    bool forceRefresh = false,
  }) => _query(accountId, null, forceRefresh);
  Stream<ValuationResult> getHoldingValuation(
    String accountId,
    HoldingKey key, {
    bool forceRefresh = false,
  }) => _query(accountId, key, forceRefresh);
  Stream<ValuationResult> _query(
    String id,
    HoldingKey? only,
    bool force,
  ) async* {
    final data = await _load(id);
    final prices = {
      for (final i in heldInstruments(data, only).values.nonNulls.toSet())
        i: _quotes.cached(i),
    };
    var failed = false;
    ValuationResult result() => (
      valuation: HoldingValuation.calculate(data, prices, only: only),
      failed: failed,
    );
    yield result();
    await for (final row in _quotes.getQuotes(
      prices.keys,
      forceRefresh: force,
    )) {
      prices[row.instrument] = row.quote;
      failed |= row.failed;
      yield result();
    }
  }
}
