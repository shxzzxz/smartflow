import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/security_data.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/yahoo_security_data.dart';

void main() {
  test(
    'HK and US quotes are exposed through the new stock quote contract',
    () async {
      for (final sample in [
        (
          code: '00700',
          exchange: SecurityExchange.hkex,
          symbol: '0700.HK',
          venue: 'HKG',
          currency: 'HKD',
        ),
        (
          code: 'AAPL',
          exchange: SecurityExchange.nasdaq,
          symbol: 'AAPL',
          venue: 'NMS',
          currency: 'USD',
        ),
      ]) {
        final time = DateTime.utc(2026, 12, 11, 8);
        var venue = sample.venue;
        final source = YahooSecurityData(
          getBytes: (uri) async {
            expect(uri.path, '/v8/finance/chart/${sample.symbol}');
            expect(uri.queryParameters['range'], '1d');
            return utf8.encode(
              jsonEncode({
                'chart': {
                  'error': null,
                  'result': [
                    {
                      'meta': {
                        'symbol': sample.symbol,
                        'exchangeName': venue,
                        'currency': sample.currency,
                        'regularMarketPrice': 501.25,
                        'chartPreviousClose': 500,
                        'regularMarketTime':
                            time.millisecondsSinceEpoch ~/ 1000,
                      },
                    },
                  ],
                },
              }),
            );
          },
        );
        final service = MarketDataAppService([source]);
        final ref = StockRef(code: sample.code, exchange: sample.exchange);
        final result = await service.getStockQuote(ref);
        expect(result.source, DataProvider.yahoo);
        expect(result.value!.lastPrice, '501.25');
        expect(result.value!.currency, sample.currency);
        expect(result.value!.time, (at: time, kind: QuoteTimeKind.snapshot));
        venue = 'WRONG';
        expect(
          (await service.getStockQuote(ref)).status,
          ObservationStatus.unavailable,
        );
        expect(
          (await service.getStockQuote(
            ref,
            source: DataProvider.eastmoney,
          )).status,
          ObservationStatus.unsupported,
        );
      }
    },
  );
}
