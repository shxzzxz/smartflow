import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/overseas_closes.dart';

void main() {
  test('HK daily close validates currency and uses the exchange date', () async {
    final day = DateTime.utc(2026, 11, 30);
    var currency = 'HKD';
    final source = OverseasCloses(
      getBytes: (uri) async {
        expect(uri.path, '/v8/finance/chart/0700.HK');
        expect(
          uri.queryParameters['period1'],
          '${day.millisecondsSinceEpoch ~/ 1000}',
        );
        expect(
          uri.queryParameters['period2'],
          '${day.add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000}',
        );
        return utf8.encode(
          jsonEncode({
            'chart': {
              'error': null,
              'result': [
                {
                  'meta': {'symbol': '0700.HK', 'currency': currency},
                  'timestamp': [day.millisecondsSinceEpoch ~/ 1000 + 5400],
                  'indicators': {
                    'quote': [
                      {
                        'close': [501.25],
                      },
                    ],
                  },
                },
              ],
            },
          }),
        );
      },
    );
    final range = (start: day, end: day);
    final prices = await source.dailyCloses((
      market: 'hk',
      code: '00700',
    ), range);
    expect(prices.single.price.toString(), '501.25');
    expect(prices.single.day, day);
    currency = 'USD';
    expect(
      await source.dailyCloses((market: 'hk', code: '00700'), range),
      isEmpty,
    );
  });
}
