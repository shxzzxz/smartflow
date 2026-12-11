import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/application/investment/investment_api.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/application/shared/financial_data/market.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/application/investment/portfolio/query/port/investment_portfolio_query_source.dart';
import 'package:smartflow/application/investment/portfolio/query/investment_quote_coordinator.dart';
import 'package:smartflow/application/investment/holding/query/port/investment_holding_query_source.dart';
import 'package:smartflow/feature/investment/presentation/investment_cost_price.dart';

const key = (platformId: 'p', productId: 'stock', venue: HoldingVenue.exchange);
final noon = DateTime.utc(2026, 12, 9, 2); // 10:00 Shanghai, Wednesday.
Money money(int n, [Currency c = Currency.cny]) =>
    Money(minorUnits: n, currency: c);
InvestmentProduct product({
  String id = 'stock',
  Currency currency = Currency.cny,
  InvestmentProductKind kind = InvestmentProductKind.stock,
}) => InvestmentProduct(
  id: id,
  code: '600000',
  name: '测试',
  currency: currency,
  kind: kind,
);
InvestmentSnapshot snapshot({
  List<InvestmentProduct>? products,
  List<HoldingState>? holdings,
  bool archived = false,
  Currency currency = Currency.cny,
  int balance = 200000,
}) => InvestmentSnapshot(
  platforms: const [InvestmentPlatformSummary(id: 'p', name: '券商')],
  products: products ?? [product(currency: currency)],
  holdings:
      holdings ??
      [
        HoldingState(
          key,
          quantity: 100000000,
          cost: 100000,
          archived: archived,
        ),
      ],
  accounts: [
    InvestmentAccount(
      id: 'a',
      platformId: 'p',
      currency: currency,
      balance: money(balance, currency),
      archived: false,
    ),
  ],
);
MarketPrice quote(
  String price, {
  Currency currency = Currency.cny,
  DateTime? time,
}) => (
  price: Decimal.parse(price),
  currency: currency,
  time: time ?? noon,
  source: DataProvider.eastmoney,
);

void main() {
  late _Repository repository;
  late _Market market;
  late _Rates rates;
  late InvestmentPortfolioQueryService query;
  late InvestmentHoldingQueryService holdingQuery;
  void build({DateTime? now}) {
    final exchange = ExchangeRateAppService(rates, (_) async => {});
    final quotes = InvestmentQuoteCoordinator(
      market: market,
      exchange: exchange,
      now: () => now ?? noon,
    );
    query = InvestmentPortfolioQueryService(
      repository: repository,
      quotes: quotes,
      exchange: exchange,
      baseCurrency: Currency.cny,
      now: () => now ?? noon,
    );
    holdingQuery = InvestmentHoldingQueryService(
      source: repository,
      quotes: quotes,
    );
    addTearDown(quotes.dispose);
  }

  setUp(() {
    repository = _Repository(snapshot());
    market = _Market();
    rates = _Rates();
  });

  tearDown(() async => repository.changes.close());

  test(
    'portfolio stream publishes local facts and quote changes without fetching on read',
    () async {
      build();
      final iterator = StreamIterator(query.watch());
      addTearDown(iterator.cancel);
      expect(
        await iterator.moveNext().timeout(const Duration(seconds: 2)),
        true,
      );
      expect(iterator.current.cashByAccount['a']!.minorUnits, 100000);
      expect(market.tradeCalls + market.closeCalls + market.navCalls, 0);

      repository.value = snapshot(balance: 250000);
      repository.changes.add(null);
      expect(
        await iterator.moveNext().timeout(const Duration(seconds: 2)),
        true,
      );
      expect(iterator.current.cashByAccount['a']!.minorUnits, 150000);

      market.trade = quote('12');
      await query.refresh();
      expect(
        await iterator.moveNext().timeout(const Duration(seconds: 2)),
        true,
      );
      expect(iterator.current.baseTotal!.minorUnits, 270000);
    },
  );

  test(
    'holding reads and refreshes use the holding query instead of the full portfolio',
    () async {
      build();
      final detail = await holdingQuery.read(key);
      expect(detail!.holding.holding.key, key);
      expect(detail.holding.value, isNull);
      expect(repository.snapshotReads, 0);
      expect(market.tradeCalls + market.closeCalls + market.navCalls, 0);
      market.trade = quote('12');
      await holdingQuery.refresh(key);
      expect(repository.snapshotReads, 0);
      expect((await holdingQuery.read(key))!.holding.value!.minorUnits, 120000);
    },
  );

  test(
    'cash subtracts all costs, including archived products; zero positions need no quote',
    () async {
      build();
      var result = await query.read();
      expect(result.cashByAccount['a']!.minorUnits, 100000);
      expect(result.holdings.single.value, isNull);
      expect(result.platformMarketValues['p'], isNull);
      expect(result.baseTotal, isNull);
      repository.value = snapshot(archived: true);
      result = await query.read();
      expect(result.cashByAccount['a']!.minorUnits, 100000);
      expect(result.baseTotal!.minorUnits, 100000);
      expect(result.holdings.single.archived, true);
      expect(result.platformMarketValues['p']!.minorUnits, 0);
      expect(result.archivedPlatformMarketValues['p'], isNull);
      repository.value = snapshot(holdings: [const HoldingState(key)]);
      result = await query.read();
      expect(result.holdings.single.value!.minorUnits, 0);
      expect(result.holdings.single.profit!.minorUnits, 0);
      expect(investmentCostPrice(result.holdings.single), '—');
      expect(result.platformMarketValues['p']!.minorUnits, 0);
      await query.refresh();
      expect(market.tradeCalls + market.closeCalls + market.navCalls, 0);
    },
  );

  test(
    'current mainland trades value the position without changing book costs',
    () async {
      market.trade = quote('12');
      build();
      await query.refresh();
      final result = await query.read();
      expect(result.holdings.single.value!.minorUnits, 120000);
      expect(result.holdings.single.profit!.minorUnits, 20000);
      expect(result.baseTotal!.minorUnits, 220000);
      expect(result.platformMarketValues['p']!.minorUnits, 120000);
      expect(result.holdings.single.quote!.basis, '最新成交价');
      expect(repository.value.holdings.single.cost, 100000);
      expect(repository.value.accounts.single.balance.minorUnits, 200000);
    },
  );

  test(
    'fallback filters unfinished daily prices, retains old valid quotes on failure',
    () async {
      market.close = quote('11', time: DateTime.utc(2026, 12, 8));
      build();
      await query.refresh();
      expect(market.through, DateTime.utc(2026, 12, 8));
      expect((await query.read()).holdings.single.value!.minorUnits, 110000);
      market.trade = quote('99', currency: Currency.usd);
      market.close = quote('100', time: DateTime.utc(2026, 12, 9));
      await query.refresh();
      var holding = (await query.read()).holdings.single;
      expect(holding.value!.minorUnits, 110000);
      expect(holding.quoteFailed, true);
      market.close = quote('9', time: DateTime.utc(2026, 12, 7));
      await query.refresh();
      holding = (await query.read()).holdings.single;
      expect(holding.quote!.price.time, DateTime.utc(2026, 12, 8));
    },
  );

  test(
    'shared instrument refreshes merge in flight; venue selects close or unit NAV',
    () async {
      final fund = product(kind: InvestmentProductKind.fund);
      const off = (
        platformId: 'p',
        productId: 'stock',
        venue: HoldingVenue.offExchange,
      );
      repository.value = snapshot(
        products: [fund],
        holdings: [
          const HoldingState(key, quantity: 1000000, cost: 100),
          const HoldingState(off, quantity: 1000000, cost: 100),
        ],
      );
      market.gate = Completer<void>();
      market.trade = quote('2');
      market.nav = quote('1.5', time: DateTime.utc(2026, 12, 8));
      build();
      final first = query.refresh();
      final second = holdingQuery.refresh(key);
      await Future<void>.delayed(Duration.zero);
      expect(market.tradeCalls, 1);
      expect(market.navCalls, 1);
      market.gate!.complete();
      await Future.wait([first, second]);
      final values = (await query.read()).holdings;
      expect(values.first.value!.minorUnits, 200);
      expect(values.last.value!.minorUnits, 150);
      expect(values.last.quote!.basis, '单位净值');
    },
  );

  test(
    'missing nonzero foreign reference rate leaves base total pending, original totals survive',
    () async {
      repository.value = snapshot(
        products: [product(currency: Currency.usd)],
        currency: Currency.usd,
      );
      market.close = quote(
        '12',
        currency: Currency.usd,
        time: DateTime.utc(2026, 12, 8),
      );
      build();
      await query.refresh();
      var result = await query.read();
      expect(result.totals[Currency.usd]!.minorUnits, 220000);
      expect(result.baseTotal, isNull);
      expect(result.platformMarketValues['p'], isNull);
      rates.value = (
        checkedAt: noon,
        quotes: {
          Currency.usd: (
            currency: Currency.usd,
            date: DateTime.utc(2026, 12, 9),
            cnyPerUnit: Rational.fromInt(7),
            source: DataProvider.safe,
          ),
        },
      );
      result = await query.read();
      expect(result.baseTotal!.minorUnits, 1540000);
      expect(result.platformMarketValues['p']!.minorUnits, 840000);
      expect(market.tradeCalls, 0);
    },
  );

  test(
    'platform market values isolate platforms and archived holdings across currencies',
    () async {
      const usdKey = (
        platformId: 'p',
        productId: 'us',
        venue: HoldingVenue.exchange,
      );
      const otherKey = (
        platformId: 'other',
        productId: 'stock',
        venue: HoldingVenue.exchange,
      );
      const archivedKey = (
        platformId: 'p',
        productId: 'archived',
        venue: HoldingVenue.exchange,
      );
      final initial = snapshot();
      repository.value = InvestmentSnapshot(
        platforms: [
          ...initial.platforms,
          const InvestmentPlatformSummary(id: 'other', name: '另一个平台'),
          const InvestmentPlatformSummary(id: 'empty', name: '空平台'),
        ],
        products: [
          product(),
          product(id: 'us', currency: Currency.usd),
          product(id: 'archived'),
        ],
        holdings: [
          ...initial.holdings,
          const HoldingState(usdKey, quantity: 100000000, cost: 100000),
          const HoldingState(otherKey, quantity: 10000000, cost: 10000),
          const HoldingState(
            archivedKey,
            quantity: 5000000,
            cost: 5000,
            archived: true,
          ),
        ],
        accounts: initial.accounts,
      );
      market.trade = quote('12');
      market.close = quote(
        '12',
        currency: Currency.usd,
        time: DateTime.utc(2026, 12, 8),
      );
      build();
      await query.refresh();
      var result = await query.read();
      expect(result.platformMarketValues['p'], isNull);
      expect(result.platformMarketValues['other']!.minorUnits, 12000);
      expect(result.platformMarketValues['empty']!.minorUnits, 0);
      expect(result.archivedPlatformMarketValues['p']!.minorUnits, 6000);
      rates.value = (
        checkedAt: noon,
        quotes: {
          Currency.usd: (
            currency: Currency.usd,
            date: noon,
            cnyPerUnit: Rational.fromInt(7),
            source: DataProvider.safe,
          ),
        },
      );
      result = await query.read();
      expect(result.platformMarketValues['p']!.minorUnits, 960000);
      expect(result.platformMarketValues['p']!.currency, Currency.cny);
      expect(result.platformMarketValues['other']!.minorUnits, 12000);
      expect(result.archivedPlatformMarketValues['p']!.minorUnits, 6000);
      final previous = repository.value;
      repository.value = InvestmentSnapshot(
        platforms: [
          const InvestmentPlatformSummary(id: 'p', name: '券商', archived: true),
          ...previous.platforms.skip(1),
        ],
        products: previous.products,
        holdings: previous.holdings,
        accounts: previous.accounts,
      );
      result = await query.read();
      expect(result.platformMarketValues['p']!.minorUnits, 0);
      expect(result.archivedPlatformMarketValues['p']!.minorUnits, 966000);
    },
  );
}

class _Repository
    implements InvestmentPortfolioQuerySource, InvestmentHoldingQuerySource {
  _Repository(this.value);
  InvestmentSnapshot value;
  final changes = StreamController<void>.broadcast();
  int snapshotReads = 0;
  @override
  Future<InvestmentSnapshot> snapshot() async {
    snapshotReads++;
    return value;
  }

  @override
  Stream<void> watchChanges() async* {
    yield null;
    yield* changes.stream;
  }

  @override
  Future<InvestmentHoldingSnapshot?> holdingSnapshot(HoldingKey key) async {
    final holding = value.holdings.where((h) => h.key == key).firstOrNull;
    if (holding == null) return null;
    return InvestmentHoldingSnapshot(
      platform: value.platforms.firstWhere((p) => p.id == key.platformId),
      holding: holding,
      product: value.products.firstWhere((p) => p.id == key.productId),
      activities: const [],
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Rates implements ExchangeQuoteStore {
  ExchangeQuoteSnapshot value = (checkedAt: null, quotes: {});
  @override
  Future<ExchangeQuoteSnapshot> read() async => value;
  @override
  Stream<ExchangeQuoteSnapshot> watch() => Stream.value(value);
  @override
  Future<void> merge(List<ExchangeQuote> quotes, DateTime checkedAt) async {}
}

class _Market implements SecurityMarketData {
  MarketPrice? trade, close, nav;
  int tradeCalls = 0, closeCalls = 0, navCalls = 0;
  DateTime? through;
  Completer<void>? gate;
  @override
  Future<Map<QuoteInstrument, Observation<MarketPrice>>> latestTrades(
    Iterable<QuoteInstrument> instruments,
    DateTime day,
  ) async {
    tradeCalls++;
    await gate?.future;
    return {
      for (final i in instruments)
        i: trade == null
            ? const Observation.absent()
            : Observation.found(trade!),
    };
  }

  @override
  Future<Observation<MarketPrice>> latestClose(
    QuoteInstrument instrument,
    DateTime through,
  ) async {
    closeCalls++;
    this.through = through;
    return close == null
        ? const Observation.absent()
        : Observation.found(close!);
  }

  @override
  Future<Observation<MarketPrice>> latestUnitNav(
    String code,
    DateTime through,
  ) async {
    navCalls++;
    await gate?.future;
    return nav == null ? const Observation.absent() : Observation.found(nav!);
  }
}
