import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/application/shared/financial_data/security_data.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/eastmoney_security_data.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/yahoo_security_data.dart';

void main() {
  const stock = StockRef(code: '000001', exchange: SecurityExchange.szse);
  final now = DateTime.utc(2026, 12, 12);
  for (final sample in [
    (code: '00700', exchange: SecurityExchange.hkex, market: '116'),
    (code: 'AAPL', exchange: SecurityExchange.nasdaq, market: '105'),
    (code: 'IBM', exchange: SecurityExchange.nyse, market: '106'),
    (code: 'SPY', exchange: SecurityExchange.amex, market: '107'),
  ]) {
    test('Eastmoney restores ${sample.exchange.code} stock names', () async {
      final requests = <Uri>[];
      final service = MarketDataAppService([
        EastmoneySecurityData(
          getBytes: (uri) async {
            requests.add(uri);
            return utf8.encode(
              jsonEncode({
                'data': {'f57': sample.code, 'f58': 'Source name'},
              }),
            );
          },
        ),
      ]);
      final result = await service.getStockInfo(
        StockRef(code: sample.code, exchange: sample.exchange),
      );
      expect(result.status, ObservationStatus.found);
      expect(result.source, DataProvider.eastmoney);
      expect(result.value!.name, 'Source name');
      expect(result.value!.industry, isNull);
      expect(result.value!.listedOn, isNull);
      expect(
        requests.single.queryParameters['secid'],
        '${sample.market}.${sample.code}',
      );
    });
  }

  test(
    'overseas names validate identity and explicit sources never fall back',
    () async {
      var calls = 0;
      final service = MarketDataAppService([
        EastmoneySecurityData(
          getBytes: (_) async {
            calls++;
            return utf8.encode('{"data":{"f57":"00999","f58":"Wrong stock"}}');
          },
        ),
        YahooSecurityData(
          getBytes: (_) async => throw StateError('Unexpected network'),
        ),
      ]);
      const ref = StockRef(code: '00700', exchange: SecurityExchange.hkex);
      expect(
        (await service.getStockInfo(ref)).reason,
        'source_response_invalid',
      );
      expect(
        (await service.getStockInfo(ref, source: DataProvider.yahoo)).status,
        ObservationStatus.unsupported,
      );
      expect(calls, 1);
      for (final ref in [
        const StockRef(code: '600000', exchange: SecurityExchange.bse),
        const StockRef(code: '700', exchange: SecurityExchange.hkex),
        const StockRef(code: '12345', exchange: SecurityExchange.nasdaq),
      ]) {
        expect(
          (await service.getStockInfo(ref)).status,
          ObservationStatus.unsupported,
        );
      }
      expect(calls, 1);
    },
  );

  test(
    'source, interface and explicit exchange isolate concurrent queries',
    () async {
      final gate = Completer<void>();
      final uris = <Uri>[];
      final service = MarketDataAppService([
        EastmoneySecurityData(
          getBytes: (uri) async {
            uris.add(uri);
            await gate.future;
            return utf8.encode(
              jsonEncode({
                'data': {
                  'f57': '000001',
                  'f58': '平安银行',
                  'f43': 11.2,
                  'f60': 11.08,
                  'f189': 19910403,
                  'f127': '银行',
                  'f86': 1800000000,
                },
              }),
            );
          },
        ),
      ], now: () => now);
      final first = service.getStockInfo(stock);
      final duplicate = service.getStockInfo(stock);
      final quote = service.getStockQuote(stock);
      final otherExchange = service.getStockInfo(
        const StockRef(code: '000001', exchange: SecurityExchange.sse),
      );
      expect(
        (await service.getStockInfo(stock, source: DataProvider.sina)).status,
        ObservationStatus.unsupported,
      );
      gate.complete();
      final info = await first;
      expect((await duplicate).value!.name, '平安银行');
      await otherExchange;
      expect(uris.length, 3);
      expect(
        uris.map((u) => u.queryParameters['secid']),
        containsAll(['0.000001', '1.000001']),
      );
      expect(info.source, DataProvider.eastmoney);
      expect(info.fetchedAt, now);
      expect(info.value!.listedOn, '1991-04-03');
      expect((await quote).value!.time, isNull);
      expect((await quote).value!.currency, isNull);
      expect((await service.getStockQuote(stock)).value!.lastPrice, '11.2');
      expect(uris.length, 4);
    },
  );

  test(
    'mismatched identities and malformed source records are unavailable',
    () async {
      final service = MarketDataAppService([
        EastmoneySecurityData(
          getBytes: (_) async =>
              utf8.encode('{"data":{"f57":"600000","f43":12}}'),
        ),
      ], now: () => now);
      final result = await service.getStockQuote(stock);
      expect(result.status, ObservationStatus.unavailable);
      expect(result.reason, 'source_response_invalid');
    },
  );

  test(
    'decimal JSON prices preserve source precision without binary rounding',
    () async {
      final source = EastmoneySecurityData(
        getBytes: (_) async => utf8.encode(
          '{"data":{"f57":"000001","f43":1.1234567890123456789,"f60":1.2e-3}}',
        ),
      );
      final result = await source.getStockQuote(stock);
      expect(result.value!.lastPrice, '1.1234567890123456789');
      expect(result.value!.previousClose, '0.0012');
    },
  );

  test(
    'previous close never fills latest price; unknown quote time remains null',
    () async {
      final service = MarketDataAppService([
        EastmoneySecurityData(
          getBytes: (_) async =>
              utf8.encode('{"data":{"f57":"000001","f43":"-","f60":"10.50"}}'),
        ),
      ], now: () => now);
      final result = await service.getStockQuote(stock);
      expect(result.status, ObservationStatus.found);
      expect(result.value!.lastPrice, isNull);
      expect(result.value!.previousClose, '10.5');
      expect(result.value!.time, isNull);
    },
  );

  test(
    'fund information parses verified share code and fee descriptions',
    () async {
      final source = EastmoneySecurityData(
        getBytes: (_) async => utf8.encode('''
      <table><tr><th>基金代码</th><td>000001（前端）</td><th>基金简称</th><td>华夏成长</td></tr>
      <tr><th>基金管理人</th><td>华夏基金</td><th>管理费率</th><td>每年0.60%</td></tr>
      <tr><th>成立日期/规模</th><td>2001-12-18 / 10亿份</td></tr></table>'''),
      );
      final result = await source.getFundInfo(
        const OffExchangeFundRef(code: '000001'),
      );
      expect(result.value!.manager, '华夏基金');
      expect(result.value!.annualFeeDescriptions!.management, '每年0.60%');
      expect(result.value!.establishedOn, '2001-12-18');
    },
  );

  test(
    'NAV selects latest source date and only joins accumulated NAV on that date',
    () async {
      final recent = DateTime.utc(2026, 12, 10, 16).millisecondsSinceEpoch;
      final older = DateTime.utc(2026, 12, 9, 16).millisecondsSinceEpoch;
      final source = EastmoneySecurityData(
        getBytes: (_) async => utf8.encode('''
      var fS_code="000001";
      var Data_netWorthTrend=[{"x":$recent,"y":1.061,"equityReturn":-0.57},{"x":$older,"y":1.055}];
      var Data_ACWorthTrend=[[$older,3.4],[$recent,3.631]];'''),
      );
      final result = await source.getLatestOffExchangeFundNav(
        const OffExchangeFundRef(code: '000001'),
      );
      expect(result.value!.navDate, '2026-12-11');
      expect(result.value!.unitNav, '1.061');
      expect(result.value!.accumulatedNav, '3.631');
      expect(result.value!.dailyReturnPct, '-0.57');
      expect(result.value!.currency, isNull);
    },
  );

  test('exchange fund pagination matches both exchange and code', () async {
    final pages = <String>[];
    final update = DateTime.utc(2026, 12, 11, 7, 35, 3);
    final source = EastmoneySecurityData(
      getBytes: (uri) async {
        final page = uri.queryParameters['pn']!;
        expect(uri.queryParameters['fields']!.split(','), contains('f124'));
        pages.add(page);
        return utf8.encode(
          jsonEncode({
            'data': {
              'total': 2,
              'diff': [
                {
                  'f12': '510300',
                  'f13': page == '1' ? 0 : 1,
                  'f2': '4.123',
                  'f18': '4.09',
                  'f5': 100,
                  'f124': update.millisecondsSinceEpoch ~/ 1000,
                },
              ],
            },
          }),
        );
      },
    );
    final result = await source.getExchangeFundQuote(
      const ExchangeFundRef(code: '510300', exchange: SecurityExchange.sse),
    );
    expect(pages, ['1', '2']);
    expect(result.value!.lastPrice, '4.123');
    expect(result.value!.volume!.unit, VolumeUnit.sourceUnit);
    expect(result.value!.time, (at: update, kind: QuoteTimeKind.snapshot));
    expect(result.value!.currency, isNull);
  });

  test(
    'ETF missing or invalid update time stays null; fetched date is never substituted',
    () async {
      for (final update in [
        null,
        '-',
        0,
        -1,
        '15:00:00',
        1796974503000,
        123.5,
      ]) {
        final service = MarketDataAppService([
          EastmoneySecurityData(
            getBytes: (_) async => utf8.encode(
              jsonEncode({
                'data': {
                  'total': 1,
                  'diff': [
                    {'f12': '510300', 'f13': 1, 'f2': '4.123', 'f124': update},
                  ],
                },
              }),
            ),
          ),
        ], now: () => now);
        final result = await service.getExchangeFundQuote(
          const ExchangeFundRef(code: '510300', exchange: SecurityExchange.sse),
        );
        expect(result.status, ObservationStatus.found);
        expect(result.fetchedAt, now);
        expect(result.value!.time, isNull, reason: 'Invalid f124: $update');
      }
    },
  );

  test(
    'ETF update seconds accept integer strings and preserve the source day',
    () async {
      final update = DateTime.utc(2026, 12, 10, 16, 30);
      final source = EastmoneySecurityData(
        getBytes: (_) async => utf8.encode(
          jsonEncode({
            'data': {
              'total': 1,
              'diff': [
                {
                  'f12': '510300',
                  'f13': 1,
                  'f2': '4.123',
                  'f124': '${update.millisecondsSinceEpoch ~/ 1000}',
                },
              ],
            },
          }),
        ),
      );
      final result = await source.getExchangeFundQuote(
        const ExchangeFundRef(code: '510300', exchange: SecurityExchange.sse),
      );
      expect(result.value!.time!.at, update);
      expect(result.value!.time!.at.add(const Duration(hours: 8)).day, 11);
      expect(result.value!.time!.kind, QuoteTimeKind.snapshot);
    },
  );

  test('LOF source fields do not inherit the ETF timestamp mapping', () async {
    final source = EastmoneySecurityData(
      getBytes: (uri) async {
        final etf = uri.queryParameters['fs']!.startsWith('b:MK0021');
        if (etf) return utf8.encode('{"data":{"total":0,"diff":[]}}');
        expect(
          uri.queryParameters['fields']!.split(','),
          isNot(contains('f124')),
        );
        return utf8.encode(
          '{"data":{"total":1,"diff":[{"f12":"166009","f13":0,"f2":"1.2","f124":1796974503}]}}',
        );
      },
    );
    final result = await source.getExchangeFundQuote(
      const ExchangeFundRef(code: '166009', exchange: SecurityExchange.szse),
    );
    expect(result.value!.lastPrice, '1.2');
    expect(result.value!.time, isNull);
  });
}
