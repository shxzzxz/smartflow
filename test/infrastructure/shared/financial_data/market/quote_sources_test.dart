import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/market.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/application/shared/financial_data/market_sources.dart';
import 'package:smartflow/infrastructure/shared/financial_data/financial_data_client.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/security_quotes.dart';

void main() {
  const key = (market: 'sh', code: '510300');
  test(
    'a dated snapshot with a price but no traded volume is not a last trade',
    () async {
      for (final volume in [0, 12]) {
        final eastmoney = EastmoneyPrices(
          getBytes: (uri) async {
            expect(uri.queryParameters['fields']!.split(','), contains('f47'));
            return utf8.encode(
              jsonEncode({
                'data': {
                  'f57': key.code,
                  'f43': 4123,
                  'f59': 3,
                  'f86': 1796004000,
                  'f47': volume,
                },
              }),
            );
          },
        );
        final tencent = TencentPrices(
          getBytes: (_) async {
            final fields = List.filled(31, '0');
            fields[2] = key.code;
            fields[3] = '4.123';
            fields[6] = '$volume';
            fields[30] = '20261130100000';
            return latin1.encode('v_sh510300="${fields.join('~')}";');
          },
        );
        for (final source in <TradeSource>[eastmoney, tencent]) {
          expect(
            (await source.latestTrades([key]))[key]?.price,
            volume == 0 ? isNull : Decimal.parse('4.123'),
          );
        }
      }
    },
  );
  test(
    'before the opening bell use the last completed daily bar, never the provisional bar',
    () async {
      final source = EastmoneyPrices(
        getBytes: (uri) async {
          expect(uri.host, 'push2his.eastmoney.com');
          expect(uri.queryParameters['fqt'], '0');
          return utf8.encode(
            jsonEncode({
              'data': {
                'code': '510300',
                'klines': ['2026-11-27,3,4.2', '2026-11-30,8,9'],
              },
            }),
          );
        },
      );
      final result = (await MarketDataAppService(
        [source],
        now: () => DateTime.utc(2026, 11, 30, 1),
      ).latestClose(key, DateTime.utc(2026, 11, 30))).value;
      expect(result!.price, Decimal.parse('4.2'));
      expect(result.source, DataProvider.eastmoney);
      expect(result.time, DateTime.utc(2026, 11, 27));
    },
  );
  test(
    'a throttled primary stays in cooldown across product requests; fallback preserves precision',
    () async {
      var hits = 0;
      final now = DateTime.utc(2026, 11, 30, 2);
      final client = FinancialDataClient(
        now: () => now,
        spacing: Duration.zero,
        transport: (_) async {
          hits++;
          throw const SourceThrottled(Duration(minutes: 3));
        },
      );
      final primary = EastmoneyPrices(getBytes: client.getBytes);
      final fallback = TencentPrices(
        getBytes: (uri) async {
          final s = uri.queryParameters['q']!;
          final f = List.filled(32, '0');
          f[2] = s.substring(2);
          f[3] = '4.123';
          f[6] = '125';
          f[30] = '20261130100000';
          return latin1.encode('v_$s="${f.join('~')}";');
        },
      );
      final service = MarketDataAppService([primary, fallback], now: () => now);
      for (final code in ['510300', '510500']) {
        final instrument = (market: 'sh', code: code);
        final res = (await service.latestTrades([
          instrument,
        ], DateTime.utc(2026, 11, 30)))[instrument]!.value;
        expect(res!.price, Decimal.parse('4.123'));
        expect(res.source, DataProvider.tencent);
      }
      expect(hits, 1);
    },
  );
}
