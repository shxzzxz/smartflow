import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/financial_data_providers.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/application/shared/financial_data/security_data.dart';
import 'package:smartflow/infrastructure/shared/financial_data/financial_data_client.dart';

void main() {
  const stock = StockRef(code: '600000', exchange: SecurityExchange.sse);
  for (final count in [22, 50, 51, 105]) {
    test(
      '$count concurrent quotes use Tencent batches within the default budget',
      () async {
        final requests = <List<String>>[];
        final service = _service((request) async {
          expect(request.uri.host, 'qt.gtimg.cn');
          final symbols = request.uri.queryParameters['q']!.split(',');
          requests.add(symbols);
          return latin1.encode(symbols.map(_row).join('\n'));
        }, spacing: const Duration(seconds: 1));
        final refs = [
          for (var i = 0; i < count; i++)
            StockRef(
              code:
                  '${i.isEven ? '600' : '000'}${i.toString().padLeft(3, '0')}',
              exchange: i.isEven ? SecurityExchange.sse : SecurityExchange.szse,
            ),
        ];
        final results = await Future.wait(refs.map(service.getStockQuote));
        expect(requests, hasLength((count + 49) ~/ 50));
        expect(requests.every((batch) => batch.length <= 50), isTrue);
        expect(requests.expand((batch) => batch).toSet(), hasLength(count));
        for (var i = 0; i < count; i++) {
          expect(results[i].status, ObservationStatus.found);
          expect(results[i].source, DataProvider.tencent);
          expect(results[i].value!.ref, refs[i]);
        }
      },
    );
  }

  test(
    'stock and exchange fund batches preserve exchange and reference type',
    () async {
      final batches = <List<String>>[];
      final service = _service((request) async {
        final symbols = request.uri.queryParameters['q']!.split(',');
        batches.add(symbols);
        return latin1.encode(symbols.map(_row).join('\n'));
      });
      const otherExchange = StockRef(
        code: '600000',
        exchange: SecurityExchange.szse,
      );
      const fund = ExchangeFundRef(
        code: '510300',
        exchange: SecurityExchange.sse,
      );
      final first = service.getStockQuote(stock);
      final second = service.getStockQuote(otherExchange);
      final third = service.getExchangeFundQuote(fund);
      expect((await first).value!.ref, stock);
      expect((await second).value!.ref, otherExchange);
      final fundResult = await third;
      expect(fundResult.value!.ref, fund);
      expect(fundResult.source, DataProvider.tencent);
      expect(batches, hasLength(1));
      expect(
        batches.single,
        unorderedEquals(['sh600000', 'sz600000', 'sh510300']),
      );
    },
  );

  test(
    'duplicate reads share a batch and a later refresh is not cached',
    () async {
      final response = Completer<List<int>>();
      var requests = 0;
      final service = _service((_) {
        requests++;
        return response.future;
      });
      final first = service.getStockQuote(stock);
      final duplicate = service.getStockQuote(stock);
      response.complete(latin1.encode(_row('sh600000')));
      expect((await first).value!.lastPrice, '12.34');
      expect((await duplicate).value!.lastPrice, '12.34');
      expect(requests, 1);
      await service.getStockQuote(stock);
      expect(requests, 2);
    },
  );

  test('missing and malformed batch members fall back individually', () async {
    final eastmoneyCodes = <String>[];
    final service = _service((request) async {
      if (request.uri.host == 'qt.gtimg.cn') {
        return latin1.encode(
          [_row('sh600000'), _row('sh600002', code: '600999')].join('\n'),
        );
      }
      final code = request.uri.queryParameters['secid']!.split('.').last;
      eastmoneyCodes.add(code);
      return utf8.encode(
        jsonEncode({
          'data': {'f57': code, 'f43': '13.5'},
        }),
      );
    });
    final results = await Future.wait([
      for (final code in ['600000', '600001', '600002'])
        service.getStockQuote(
          StockRef(code: code, exchange: SecurityExchange.sse),
        ),
    ]);
    expect(results.map((result) => result.source), [
      DataProvider.tencent,
      DataProvider.eastmoney,
      DataProvider.eastmoney,
    ]);
    expect(eastmoneyCodes, unorderedEquals(['600001', '600002']));
  });

  test(
    'batch failure falls back but a pinned Tencent query stays isolated',
    () async {
      var eastmoneyCalls = 0;
      final service = _service((request) async {
        if (request.uri.host == 'qt.gtimg.cn') {
          throw const FormatException('Bad batch');
        }
        eastmoneyCalls++;
        return utf8.encode('{"data":{"f57":"600000","f43":"13.5"}}');
      });
      expect(
        (await service.getStockQuote(stock)).source,
        DataProvider.eastmoney,
      );
      final pinned = await service.getStockQuote(
        stock,
        source: DataProvider.tencent,
      );
      expect(pinned.status, ObservationStatus.unavailable);
      expect(eastmoneyCalls, 1);
    },
  );

  test(
    'snapshot prices are not gated by trading day or positive volume',
    () async {
      final service = _service(
        (_) async => latin1.encode(
          _row('sh600000', price: '1.1234567890123456789', volume: '0'),
        ),
      );
      final result = await service.getStockQuote(
        stock,
        source: DataProvider.tencent,
      );
      expect(result.status, ObservationStatus.found);
      expect(result.value!.lastPrice, '1.1234567890123456789');
      expect(result.value!.previousClose, '11.2');
      expect(result.value!.time, (
        at: DateTime.utc(2026, 12, 10, 7),
        kind: QuoteTimeKind.snapshot,
      ));
      expect(result.value!.currency, isNull);
    },
  );

  test(
    'previous close and invalid update time remain separate from latest price',
    () async {
      final service = _service(
        (_) async =>
            latin1.encode(_row('sh600000', price: '-', time: '20260230150000')),
      );
      final result = await service.getStockQuote(
        stock,
        source: DataProvider.tencent,
      );
      expect(result.status, ObservationStatus.found);
      expect(result.value!.lastPrice, isNull);
      expect(result.value!.previousClose, '11.2');
      expect(result.value!.time, isNull);
    },
  );

  test('unsupported exchanges do not send Tencent requests', () async {
    final service = _service(
      (_) async => throw StateError('Unexpected network'),
    );
    final result = await service.getStockQuote(
      const StockRef(code: '00700', exchange: SecurityExchange.hkex),
      source: DataProvider.tencent,
    );
    expect(result.status, ObservationStatus.unsupported);
  });
}

MarketDataAppService _service(
  FinancialTransport transport, {
  Duration spacing = Duration.zero,
}) {
  final container = ProviderContainer(
    overrides: [
      financialDataClientProvider.overrideWithValue(
        FinancialDataClient(transport: transport, spacing: spacing),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container.read(marketDataAppServiceProvider);
}

String _row(
  String symbol, {
  String? code,
  String price = '12.34',
  String volume = '100',
  String time = '20261210150000',
}) {
  final fields = List.filled(35, '');
  fields[2] = code ?? symbol.substring(2);
  fields[3] = price;
  fields[4] = '11.20';
  fields[5] = '11.30';
  fields[6] = volume;
  fields[30] = time;
  return 'v_$symbol="${fields.join('~')}";';
}
