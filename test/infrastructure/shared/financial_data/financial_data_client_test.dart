import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/security_data.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/infrastructure/shared/financial_data/financial_data_client.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/eastmoney_security_data.dart';

void main() {
  final day = DateTime.utc(2026, 12, 1);
  test(
    'stock info and quote share only an in-flight physical request',
    () async {
      final response = Completer<List<int>>();
      var hits = 0;
      final client = FinancialDataClient(
        spacing: Duration.zero,
        transport: (_) {
          hits++;
          return response.future;
        },
      );
      final service = MarketDataAppService([
        EastmoneySecurityData(getBytes: client.getBytes),
      ]);
      const ref = StockRef(code: '000001', exchange: SecurityExchange.szse);
      final info = service.getStockInfo(ref);
      final quote = service.getStockQuote(ref);
      response.complete(
        utf8.encode('{"data":{"f57":"000001","f58":"平安银行","f43":11.2}}'),
      );
      expect((await info).value!.name, '平安银行');
      expect((await quote).value!.lastPrice, '11.2');
      expect(hits, 1);
      await service.getStockInfo(ref);
      expect(hits, 2);
    },
  );
  test(
    'queued sibling endpoint observes cooldown while distinct quotas remain available',
    () async {
      var now = day;
      final calls = <String>[];
      final client = FinancialDataClient(
        now: () => now,
        spacing: Duration.zero,
        transport: (r) async {
          calls.add(r.uri.host);
          if (calls.length == 1) {
            throw const SourceThrottled(Duration(minutes: 2));
          }
          return utf8.encode('{}');
        },
      );
      final a = Uri.https('push2.eastmoney.com', '/a');
      final b = Uri.https('push2his.eastmoney.com', '/b');
      await Future.wait([
        expectLater(client.getBytes(a), throwsA(isA<SourceThrottled>())),
        expectLater(client.getBytes(b), throwsA(isA<SourceThrottled>())),
      ]);
      await client.getJson(Uri.https('datacenter-web.eastmoney.com', '/rates'));
      now = now.add(const Duration(minutes: 2));
      await client.getBytes(b);
      expect(calls, [a.host, 'datacenter-web.eastmoney.com', b.host]);
    },
  );
  for (final scenario in [
    (
      name:
          'expired queue entries do not issue requests after the quota is released',
      budget: const Duration(milliseconds: 20),
      fireTimeoutEarly: false,
    ),
    (
      name:
          'timed-out queue entries do not issue requests before the clock deadline',
      budget: const Duration(minutes: 1),
      fireTimeoutEarly: true,
    ),
  ]) {
    test(scenario.name, () async {
      final started = Completer<void>(), gate = Completer<List<int>>();
      final calls = <String>[];
      final client = FinancialDataClient(
        spacing: Duration.zero,
        transport: (r) async {
          calls.add(r.uri.path);
          if (r.uri.path == '/busy') {
            started.complete();
            return gate.future;
          }
          return [];
        },
      );
      Future<List<int>> read(String path) =>
          client.getBytes(Uri.https('qt.gtimg.cn', path));
      final busy = read('/busy');
      await started.future;
      await expectLater(
        runZoned(
          () => financialQuery(() => read('/expired'), budget: scenario.budget),
          // Keep the clock deadline in the future while firing the timeout.
          zoneSpecification: scenario.fireTimeoutEarly
              ? ZoneSpecification(
                  createTimer: (self, parent, zone, duration, callback) =>
                      parent.createTimer(zone, Duration.zero, callback),
                )
              : null,
        ),
        throwsA(isA<TimeoutException>()),
      );
      gate.complete([]);
      await busy;
      await read('/fresh');
      expect(calls, ['/busy', '/fresh']);
    });
  }
  test(
    'one query timing out does not cancel an independent in-flight shared read',
    () async {
      final started = Completer<void>(), response = Completer<List<int>>();
      var hits = 0;
      final client = FinancialDataClient(
        spacing: Duration.zero,
        transport: (_) {
          hits++;
          started.complete();
          return response.future;
        },
      );
      final uri = Uri.https('qt.gtimg.cn', '/shared');
      final reading = financialQuery(() => client.getBytes(uri));
      await started.future;
      await expectLater(
        runZoned(
          () => financialQuery(
            () => client.getBytes(uri),
            budget: const Duration(minutes: 1),
          ),
          zoneSpecification: ZoneSpecification(
            createTimer: (self, parent, zone, duration, callback) =>
                parent.createTimer(zone, Duration.zero, callback),
          ),
        ),
        throwsA(isA<TimeoutException>()),
      );
      response.complete([1, 2, 3]);
      expect(await reading, [1, 2, 3]);
      expect(hits, 1);
    },
  );
}
