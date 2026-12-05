import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/infrastructure/shared/financial_data/financial_data_client.dart';

void main() {
  final day = DateTime.utc(2026, 12, 1);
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
