import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/investment/quote_query.dart';
import 'package:smartflow/application/investment/holding_valuation.dart';
import 'package:smartflow/application/investment/investment_service.dart';

class _Source implements TradeSource, CloseSource, NavSource {
  _Source(this.name, this.answer);
  @override
  final String name;
  final FutureOr<InvestmentQuote?> Function(
    QuoteInstrument,
    QuoteBasis,
    DateTime,
  )
  answer;
  @override
  String get limitGroup => name;
  @override
  int get batchSize => 50;
  @override
  Future<Map<QuoteInstrument, LastTrade>> latestTrades(
    List<QuoteInstrument> keys,
  ) async => {
    for (final k in keys)
      if (await answer(k, QuoteBasis.latest, DateTime.utc(2026, 11, 30, 2))
          case final q?)
        k: (tradedAt: q.time, price: q.price),
  };
  @override
  Future<List<DailyPrice>> dailyCloses(
    QuoteInstrument k,
    DateRange range,
  ) async => [
    if (await answer(k, QuoteBasis.close, range.end) case final q?)
      (day: quoteDay(q.time), price: q.price),
  ];
  @override
  Future<List<DailyPrice>> unitNavs(String code, DateRange range) async => [
    if (await answer((market: 'fund', code: code), QuoteBasis.nav, range.end)
        case final q?)
      (day: quoteDay(q.time), price: q.price),
  ];
}

InvestmentQuote _price(
  QuoteBasis basis,
  DateTime at,
  String source, {
  int price = 10,
}) => (basis: basis, time: at, source: source, price: Decimal.fromInt(price));
void main() {
  const stock = (market: 'sh', code: '510300'),
      fund = (market: 'fund', code: '110011');
  test(
    'a Monday with no new trade falls back without suppressing other products or later trades',
    () async {
      final friday = DateTime.utc(2026, 2, 13);
      var now = DateTime.utc(2026, 2, 16, 2);
      const another = (market: 'sz', code: '000001');
      final calls = <String>[];
      var newTrade = false;
      final source = _Source('source', (i, basis, _) {
        calls.add('${i.code}/${basis.name}');
        if (basis == QuoteBasis.close) return _price(basis, friday, 'source');
        return _price(basis, i == another || newTrade ? now : friday, 'source');
      });
      final query = QuoteQuery(
        [source],
        now: () => now,
        spacing: Duration.zero,
      );
      final fallback = (await query.getQuotes([stock]).single).quote!;
      expect(
        (fallback.basis, fallback.time, fallback.source),
        (QuoteBasis.close, friday, 'source'),
      );
      expect(calls, ['510300/latest', '510300/close']);
      newTrade = true;
      now = now.add(const Duration(seconds: 30));
      await query.getQuotes([stock]).single;
      expect((await query.getQuotes([another]).single).quote!.time, now);
      expect(calls, ['510300/latest', '510300/close', '000001/latest']);
      now = now.add(const Duration(seconds: 30));
      final fresh = (await query.getQuotes([stock]).single).quote!;
      expect((fresh.basis, fresh.time), (QuoteBasis.latest, now));
    },
  );
  test(
    'no year ceiling: request a Monday trade and ignore an unfinished same-day bar until close',
    () async {
      final monday = DateTime.utc(2027, 1, 11),
          friday = DateTime.utc(2027, 1, 8);
      var now = monday.add(const Duration(hours: 2));
      final calls = <QuoteBasis>[];
      final query = QuoteQuery(
        [
          for (final source in ['primary', 'backup'])
            _Source(source, (i, basis, _) {
              calls.add(basis);
              if (basis == QuoteBasis.latest) return null;
              return _price(
                basis,
                source == 'primary' ? monday : friday,
                source,
              );
            }),
        ],
        now: () => now,
        spacing: Duration.zero,
      );
      final first = (await query.getQuotes([stock]).single).quote!;
      expect((first.time, first.source), (friday, 'backup'));
      expect(calls, [
        QuoteBasis.latest,
        QuoteBasis.latest,
        QuoteBasis.close,
        QuoteBasis.close,
      ]);
      calls.clear();
      now = monday.add(const Duration(hours: 7));
      final close = (await query.getQuotes([stock]).single).quote!;
      expect(
        (close.basis, close.time, close.source),
        (QuoteBasis.close, monday, 'primary'),
      );
      expect(calls, [QuoteBasis.close]);
    },
  );
  test(
    'a cached prior-day tick does not mask the last confirmed close',
    () async {
      final friday = DateTime.utc(2026, 11, 27);
      final mondayTick = DateTime.utc(2026, 11, 30, 6, 30);
      var now = mondayTick;
      final source = _Source(
        'source',
        (_, basis, _) => _price(
          basis,
          basis == QuoteBasis.latest ? mondayTick : friday,
          'source',
        ),
      );
      final query = QuoteQuery(
        [source],
        now: () => now,
        spacing: Duration.zero,
      );
      expect(
        (await query.getQuotes([stock]).single).quote!.basis,
        QuoteBasis.latest,
      );
      now = DateTime.utc(2026, 12, 1, 2);
      final fallback = (await query.getQuotes([stock]).single).quote!;
      expect((fallback.basis, fallback.time), (QuoteBasis.close, friday));
    },
  );
  test(
    'first manual refresh bypasses a fresh ordinary check; repeat taps and cache reads do not renew freshness',
    () async {
      var now = DateTime.utc(2026, 11, 30, 2), calls = 0;
      final source = _Source('source', (i, b, t) {
        calls++;
        return _price(b, now, 'source');
      });
      final q = QuoteQuery([source], now: () => now, spacing: Duration.zero);
      await q.getQuotes([stock]).single;
      await q.getQuotes([stock], forceRefresh: true).single;
      await q.getQuotes([stock], forceRefresh: true).single;
      expect(calls, 2);
      now = now.add(const Duration(seconds: 59));
      await q.getQuotes([stock]).single;
      now = now.add(const Duration(seconds: 1));
      await q.getQuotes([stock]).single;
      expect(calls, 3);
    },
  );
  test(
    'both latest sources precede any close, and yesterday’s tick cannot masquerade as today’s',
    () async {
      var now = DateTime.utc(2026, 11, 30, 2), backupWorks = true;
      final calls = <String>[];
      final before = DateTime.utc(2026, 11, 27, 7);
      final sources = [
        for (final name in ['primary', 'backup'])
          _Source(name, (i, b, t) {
            calls.add('$name/${b.name}');
            if (b == QuoteBasis.latest) {
              return name == 'primary'
                  ? _price(b, before, name)
                  : backupWorks
                  ? _price(b, t, name)
                  : null;
            }
            return _price(b, before, name);
          }),
      ];
      final query = QuoteQuery(sources, now: () => now, spacing: Duration.zero);
      expect(
        (await query.getQuotes([stock, stock]).single).quote!.source,
        'backup',
      );
      expect(calls, ['primary/latest', 'backup/latest']);
      // A different product has no usable intraday value; back off failures and retain the close.
      calls.clear();
      backupWorks = false;
      const another = (market: 'sz', code: '000001');
      final fallback = await query.getQuotes([another]).single;
      expect(fallback.quote!.basis, QuoteBasis.close);
      expect(fallback.failed, isTrue);
      expect(calls, ['primary/latest', 'backup/latest', 'primary/close']);
      now = now.add(const Duration(seconds: 20));
      await query.getQuotes([another]).single;
      expect(calls, hasLength(3));
      backupWorks = true;
      now = now.add(const Duration(minutes: 1));
      expect(
        (await query.getQuotes([another]).single).quote!.basis,
        QuoteBasis.latest,
      );
    },
  );
  test(
    'finished close survives repeat visits; NAV pending disclosure uses its own check clock',
    () async {
      var now = DateTime.utc(2026, 11, 30, 8), calls = 0;
      final source = _Source('source', (i, b, t) {
        calls++;
        return _price(
          b,
          b == QuoteBasis.close
              ? DateTime.utc(2026, 11, 30, 7)
              : DateTime.utc(2026, 11, 27),
          'source',
        );
      });
      final query = QuoteQuery(
        [source],
        now: () => now,
        spacing: Duration.zero,
      );
      await query.getQuotes([stock, fund]).toList();
      expect(calls, 2);
      now = now.add(const Duration(minutes: 29));
      await query.getQuotes([stock, fund]).toList();
      expect(calls, 2);
      now = now.add(const Duration(minutes: 1));
      final values = await query.getQuotes([stock, fund]).toList();
      expect(calls, 3);
      expect(
        values.singleWhere((r) => r.instrument == fund).quote!.time,
        DateTime.utc(2026, 11, 27),
      );
    },
  );
  test(
    'same LOF held in two venues uses separate quotes; unpriced holding never contributes its cost as a market value',
    () {
      final now = DateTime.utc(2026, 11, 30, 7);
      const product = (id: 'p', market: 'fund', code: '161725', name: 'LOF');
      final events = <InvestmentEvent>[
        for (final v in [InvestmentVenue.exchange, InvestmentVenue.fund])
          (
            id: v.name,
            book: 'b',
            product: 'p',
            venue: v,
            kind: InvestmentKind.opening,
            time: now,
            quantity: 1000000,
            amount: 900,
            fee: 0,
            note: null,
          ),
      ];
      final InvestmentAccountData account = (
        name: '投资',
        archived: false,
        balance: 2000,
        products: {'p': product},
        portfolio: InvestmentPortfolio.replay(events),
      );

      final partial = HoldingValuation.calculate(account, {
        (market: 'sz', code: '161725'): _price(QuoteBasis.latest, now, 'one'),
      });
      expect(partial.total, isNull);
      expect(partial.missing, 1);
      final full = HoldingValuation.calculate(account, {
        (market: 'sz', code: '161725'): _price(QuoteBasis.latest, now, 'one'),
        (market: 'fund', code: '161725'): _price(
          QuoteBasis.nav,
          now,
          'two',
          price: 12,
        ),
      });
      expect(full.cash.minorUnits, 200);
      expect(full.total!.minorUnits, 2400);
    },
  );
}
