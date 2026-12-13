import 'dart:async';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/security_data.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';

class _Source extends SecurityDataSource {
  _Source(this.provider);
  @override
  final DataProvider provider;
  int calls = 0;
  Completer<void>? gate;
  bool fail = false, mismatch = false, invalidPrice = false;
  @override
  Future<Observation<StockInfo>> getStockInfo(StockRef ref) async {
    calls++;
    return Observation.found(StockInfo(ref: ref, name: 'Stock name'));
  }

  @override
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(
    StockRef ref,
  ) async {
    calls++;
    await gate?.future;
    if (fail) throw const FormatException('Invalid source');
    return Observation.found(
      SecurityQuote(
        ref: mismatch
            ? const StockRef(code: '600001', exchange: SecurityExchange.sse)
            : ref,
        lastPrice: invalidPrice ? '-1' : '12',
        previousClose: '10',
      ),
    );
  }
}

void main() {
  const ref = StockRef(code: '600000', exchange: SecurityExchange.sse);
  test('mainland quotes prefer Tencent and fall back to Eastmoney', () async {
    final tencent = _Source(DataProvider.tencent);
    final eastmoney = _Source(DataProvider.eastmoney);
    final service = MarketDataAppService([eastmoney, tencent]);
    expect((await service.getStockQuote(ref)).source, DataProvider.tencent);
    expect(eastmoney.calls, 0);
    tencent.fail = true;
    expect((await service.getStockQuote(ref)).source, DataProvider.eastmoney);
    expect(eastmoney.calls, 1);
    expect(
      (await service.getStockQuote(ref, source: DataProvider.tencent)).status,
      ObservationStatus.unavailable,
    );
    expect(eastmoney.calls, 1);
  });

  test('overseas info and quotes use operation-specific defaults', () async {
    final eastmoney = _Source(DataProvider.eastmoney);
    final yahoo = _Source(DataProvider.yahoo);
    final service = MarketDataAppService([yahoo, eastmoney]);
    for (final exchange in [
      SecurityExchange.hkex,
      SecurityExchange.nasdaq,
      SecurityExchange.nyse,
      SecurityExchange.amex,
    ]) {
      final overseas = StockRef(code: 'TEST', exchange: exchange);
      expect(
        (await service.getStockInfo(overseas)).source,
        DataProvider.eastmoney,
      );
      expect(
        (await service.getStockQuote(overseas)).source,
        DataProvider.yahoo,
      );
    }
  });

  test('default and pinned sources remain isolated without fallback', () async {
    final eastmoney = _Source(DataProvider.eastmoney);
    final yahoo = _Source(DataProvider.yahoo);
    final service = MarketDataAppService([eastmoney, yahoo]);
    expect((await service.getStockQuote(ref)).source, DataProvider.eastmoney);
    expect(
      (await service.getStockQuote(ref, source: DataProvider.yahoo)).source,
      DataProvider.yahoo,
    );
    yahoo.fail = true;
    expect(
      (await service.getStockQuote(ref, source: DataProvider.yahoo)).status,
      ObservationStatus.unavailable,
    );
    expect(eastmoney.calls, 1);
    expect(
      (await service.getStockQuote(ref, source: DataProvider.sina)).status,
      ObservationStatus.unsupported,
    );
  });

  test(
    'identical refs merge concurrent reads and failures can be retried',
    () async {
      final source = _Source(DataProvider.eastmoney)..gate = Completer<void>();
      final service = MarketDataAppService([source]);
      final first = service.getStockQuote(ref);
      final second = service.getStockQuote(
        const StockRef(code: '600000', exchange: SecurityExchange.sse),
      );
      expect(source.calls, 1);
      source.gate!.complete();
      expect((await first).status, ObservationStatus.found);
      expect((await second).status, ObservationStatus.found);
      source.fail = true;
      expect(
        (await service.getStockQuote(ref)).status,
        ObservationStatus.unavailable,
      );
      source.fail = false;
      expect(
        (await service.getStockQuote(ref)).status,
        ObservationStatus.found,
      );
      expect(source.calls, 3);
    },
  );

  test(
    'invalid identity and non-positive prices are rejected at the financial boundary',
    () async {
      final source = _Source(DataProvider.eastmoney);
      final service = MarketDataAppService([source]);
      source.mismatch = true;
      expect(
        (await service.getStockQuote(ref)).reason,
        'source_response_invalid',
      );
      source.mismatch = false;
      source.invalidPrice = true;
      expect(
        (await service.getStockQuote(ref)).reason,
        'source_response_invalid',
      );
      source.invalidPrice = false;
      final result = await service.getStockQuote(ref);
      expect(result.value!.currency, isNull);
      expect(result.value!.time, isNull);
      expect(result.status, ObservationStatus.found);
    },
  );
}
