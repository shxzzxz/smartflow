import '../../../../core/money/money.dart';
import '../../../../core/money/currency.dart';
import '../../../../core/money/booking_rates.dart';
import '../../../../domain/investment/service/investment_valuation.dart';
import '../../../shared/financial_data/exchange_rate_app_service.dart';
import '../../../shared/financial_data/cross_rate.dart';
import '../../../shared/query_streams.dart';
import '../../holding/query/investment_holding_read_models.dart';
import 'investment_quote_coordinator.dart';
import 'investment_portfolio_read_models.dart';
import 'port/investment_portfolio_query_source.dart';

class InvestmentPortfolioQueryService {
  InvestmentPortfolioQueryService({
    required this.repository,
    required this.quotes,
    required this.exchange,
    required this.baseCurrency,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;
  final InvestmentPortfolioQuerySource repository;
  final InvestmentQuoteCoordinator quotes;
  final ExchangeRateAppService exchange;
  final Currency baseCurrency;
  final DateTime Function() _now;
  static const _valuation = InvestmentValuation();

  Stream<InvestmentPortfolio> watch() =>
      switchMapStreams<void, InvestmentPortfolio>(
        combineLatestStreams<Object?>([
          repository.watchChanges().map((_) => null),
          exchange.watchLocal().map((_) => null),
          quotes.watchChanges().map((_) => null),
        ]).map((_) {}),
        (_) => Stream.fromFuture(read()),
      );

  Future<InvestmentPortfolio> read() async {
    final snapshot = await repository.snapshot();
    final rates = await exchange.watchLocal().first;
    final products = {for (final p in snapshot.products) p.id: p};
    final activePlatforms = snapshot.platforms
        .where((p) => !p.archived)
        .map((p) => p.id)
        .toSet();
    final cash = <String, Money>{};
    for (final a in snapshot.accounts) {
      cash[a.id] = _valuation.cash(a, snapshot.holdings, snapshot.products);
    }
    final holdings = <ValuedHolding>[];
    for (final h in snapshot.holdings) {
      final p = products[h.key.productId]!;
      holdings.add(
        quotes.valueHolding(
          h,
          p,
          archived: !activePlatforms.contains(h.key.platformId) || h.archived,
        ),
      );
    }
    final totals = <Currency, Money?>{};
    void add(Currency c, Money? value) {
      if (totals.containsKey(c) && totals[c] == null) return;
      totals[c] = value == null ? null : (totals[c] ?? Money.zero(c)) + value;
    }

    for (final a in snapshot.accounts.where(
      (a) => activePlatforms.contains(a.platformId),
    )) {
      add(a.currency, cash[a.id]);
    }
    for (final h in holdings.where((h) => !h.archived)) {
      add(h.product.currency, h.value);
    }
    Money? toBase(Map<Currency, Money?> amounts) {
      var total = Money.zero(baseCurrency);
      for (final entry in amounts.entries) {
        final amount = entry.value;
        if (amount == null) {
          return null;
        }
        if (amount.minorUnits == 0) continue;
        final quote = referenceRate(
          original: entry.key,
          base: baseCurrency,
          asOf: _now(),
          quotes: rates.quotes,
        );
        if (quote == null) {
          return null;
        }
        total =
            total +
            BookingRates(baseCurrency, {
              entry.key: quote.rate,
            }).book(amount).baseAmount;
      }
      return total;
    }

    Map<String, Money?> platformValues({required bool archived}) => {
      for (final platform in snapshot.platforms)
        platform.id: toBase(_holdingTotals(platform.id, holdings, archived)),
    };

    return InvestmentPortfolio(
      snapshot: snapshot,
      holdings: holdings,
      cashByAccount: Map.unmodifiable(cash),
      totals: Map.unmodifiable(totals),
      baseTotal: toBase(totals),
      platformMarketValues: Map.unmodifiable(platformValues(archived: false)),
      archivedPlatformMarketValues: Map.unmodifiable(
        platformValues(archived: true),
      ),
    );
  }

  Map<Currency, Money?> _holdingTotals(
    String platformId,
    List<ValuedHolding> holdings,
    bool archived,
  ) {
    final totals = <Currency, Money?>{};
    for (final holding in holdings.where(
      (h) => h.holding.key.platformId == platformId && h.archived == archived,
    )) {
      final currency = holding.product.currency;
      if (totals.containsKey(currency) && totals[currency] == null) continue;
      totals[currency] = holding.value == null
          ? null
          : (totals[currency] ?? Money.zero(currency)) + holding.value!;
    }
    return totals;
  }

  Future<void> refresh() async {
    final snapshot = await repository.snapshot();
    final active = snapshot.platforms
        .where((p) => !p.archived)
        .map((p) => p.id)
        .toSet();
    final products = {for (final p in snapshot.products) p.id: p};
    await quotes.refresh([
      for (final h in snapshot.holdings)
        if (h.quantity != 0 && !h.archived && active.contains(h.key.platformId))
          (product: products[h.key.productId]!, venue: h.key.venue),
    ]);
  }
}
