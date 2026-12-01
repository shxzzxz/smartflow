import 'dart:convert';
import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/investment/quote_query.dart';
import 'package:smartflow/infrastructure/investment/quote_sources.dart';

void main() {
  const key = (market: 'sh', code: '510300');
  test(
    'a dated snapshot with a price but no traded volume is not a last trade',
    () async {
      for (final volume in [0, 12]) {
        final eastmoney = EastmoneyQuotes(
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
        final tencent = TencentQuotes(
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
      final source = EastmoneyQuotes(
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
      final result = (await QuoteQuery(
        [source],
        now: () => DateTime.utc(2026, 11, 30, 1),
      ).getQuotes([key]).single).quote;
      expect(result!.price, Decimal.parse('4.2'));
      expect(result.basis, QuoteBasis.close);
      expect(result.time, DateTime.utc(2026, 11, 27));
    },
  );
  test(
    'a throttled primary stays in cooldown across product requests; fallback preserves precision',
    () async {
      var hits = 0;
      final now = DateTime.utc(2026, 11, 30, 2);
      final primary = EastmoneyQuotes(
        getBytes: (_) async {
          hits++;
          throw const QuoteThrottled(Duration(minutes: 3));
        },
      );
      final fallback = TencentQuotes(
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
      final service = QuoteQuery(
        [primary, fallback],
        now: () => now,
        spacing: Duration.zero,
      );
      for (final code in ['510300', '510500']) {
        final res = (await service.getQuotes([
          (market: 'sh', code: code),
        ], forceRefresh: true).single).quote;
        expect(res!.price, Decimal.parse('4.123'));
        expect(res.source, '腾讯财经');
      }
      expect(hits, 1);
    },
  );
}
