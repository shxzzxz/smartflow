import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/market.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/infrastructure/shared/financial_data/financial_data_client.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/product_names.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/security_quotes.dart';

void main() {
  final day = DateTime.utc(2026, 12, 1);
  test(
    'product name and NAV share the in-flight fund profile, not a persistent cache',
    () async {
      final profile = Completer<List<int>>();
      var hits = 0;
      final client = FinancialDataClient(
        spacing: Duration.zero,
        transport: (r) {
          hits++;
          return profile.future;
        },
      );
      final nav = EastmoneyFundProfile(getBytes: client.getBytes);
      final names = MarketDataAppService([FundProductNames(nav), nav]);
      expect(
        (await names.lookupProductNameFrom(
          const QueryTarget.online(DataProvider.tencent),
          ProductMarket.fund,
          '110011',
        )).status,
        ObservationStatus.unsupported,
      );
      expect(hits, 0);
      final name = names.lookupProductName(ProductMarket.fund, '110011');
      final prices = nav.unitNavs('110011', (start: day, end: day));
      profile.complete(
        utf8.encode(
          'var fS_code="110011"; var fS_name="基金"; var Data_netWorthTrend=[{"x":${day.millisecondsSinceEpoch},"y":1.23}];',
        ),
      );
      expect((await name).value?.name, '基金');
      expect((await prices).single.price.toString(), '1.23');
      expect(hits, 1);
      await names.lookupProductName(ProductMarket.fund, '110011');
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
  test(
    'expired queue entries do not issue requests after the quota is released',
    () async {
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
        financialQuery(
          () => read('/expired'),
          budget: const Duration(milliseconds: 20),
        ),
        throwsA(isA<TimeoutException>()),
      );
      gate.complete([]);
      await busy;
      await read('/fresh');
      expect(calls, ['/busy', '/fresh']);
    },
  );
}
