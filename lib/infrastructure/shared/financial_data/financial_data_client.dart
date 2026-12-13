import '../../../application/shared/financial_data/query_budget.dart';
export '../../../application/shared/financial_data/query_budget.dart'
    show financialQuery;
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

enum QuotaGroup {
  safe,
  chinamoney,
  eastmoneyRates,
  eastmoneyQuotes,
  fundProfile,
  tencent,
  yahoo;

  static QuotaGroup forUri(Uri uri) => switch (uri.host) {
    'www.safe.gov.cn' => safe,
    'query1.finance.yahoo.com' => yahoo,
    'www.chinamoney.com.cn' => chinamoney,
    'datacenter-web.eastmoney.com' => eastmoneyRates,
    'push2.eastmoney.com' ||
    'push2his.eastmoney.com' ||
    'push2delay.eastmoney.com' ||
    '88.push2.eastmoney.com' => eastmoneyQuotes,
    'fund.eastmoney.com' || 'fundf10.eastmoney.com' => fundProfile,
    'qt.gtimg.cn' || 'proxy.finance.qq.com' => tencent,
    _ => throw ArgumentError('Unknown financial data source: ${uri.host}'),
  };
}

class QuotaPolicy {
  const QuotaPolicy({
    this.spacing = const Duration(seconds: 1),
    this.cooldown = const Duration(minutes: 5),
  });
  final Duration spacing;
  final Duration cooldown;
}

class SourceThrottled implements Exception {
  const SourceThrottled([this.retryAfter]);
  final Duration? retryAfter;
}

typedef FinancialRequest = ({Uri uri, String? form, String? accept});
typedef FinancialTransport = Future<List<int>> Function(FinancialRequest);
typedef FinancialReadBytes = Future<List<int>> Function(Uri);

/// One per application. Only concurrent identical reads are shared; no data cache.
class FinancialDataClient {
  FinancialDataClient({
    FinancialTransport? transport,
    DateTime Function()? now,
    Duration spacing = const Duration(seconds: 1),
    Map<QuotaGroup, QuotaPolicy> policies = const {},
  }) : _transport = transport ?? _send,
       _default = QuotaPolicy(spacing: spacing),
       _policies = Map.unmodifiable(policies),
       _now = now ?? DateTime.now;
  final FinancialTransport _transport;
  final DateTime Function() _now;
  final QuotaPolicy _default;
  final Map<QuotaGroup, QuotaPolicy> _policies;
  final _queue = <QuotaGroup, Future<void>>{};
  final _next = <QuotaGroup, DateTime>{}, _cooldown = <QuotaGroup, DateTime>{};
  final _strikes = <QuotaGroup, int>{};
  final _pending = <FinancialRequest, Future<List<int>>>{};

  Future<List<int>> getBytes(Uri uri) =>
      _read((uri: uri, form: null, accept: null));
  Future<Object?> getJson(Uri uri) async => jsonDecode(
    utf8.decode(
      await _read((uri: uri, form: null, accept: 'application/json')),
    ),
  );
  Future<List<int>> queryForm(Uri uri, Map<String, String> fields) {
    final keys = fields.keys.toList()..sort();
    return _read((
      uri: uri,
      form: Uri(
        queryParameters: {for (final key in keys) key: fields[key]!},
      ).query,
      accept: null,
    ));
  }

  Future<List<int>> _read(FinancialRequest request) {
    final budget = FinancialQueryBudget.current;
    budget.check();
    final group = QuotaGroup.forUri(request.uri);
    final policy = _policies[group] ?? _default;
    final work = _pending.putIfAbsent(request, () {
      final result = (_queue[group] ?? Future<void>.value()).then((_) async {
        budget.check();
        final remaining = _cooldown[group]?.difference(_now());
        if (remaining != null && remaining > Duration.zero) {
          throw SourceThrottled(remaining);
        }
        final wait = _next[group]?.difference(_now());
        if (wait != null && wait > Duration.zero) {
          budget.check(wait);
          await Future<void>.delayed(wait);
        }
        budget.check();
        _next[group] = _now().add(policy.spacing);
        try {
          final bytes = await _transport(request);
          _strikes.remove(group);
          return List<int>.unmodifiable(bytes);
        } on SourceThrottled catch (error) {
          final n = math.min(3, _strikes[group] ?? 0);
          _strikes[group] = n + 1;
          _cooldown[group] = _now().add(
            error.retryAfter ?? policy.cooldown * (1 << n),
          );
          rethrow;
        }
      });
      _queue[group] = result.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {},
      );
      return result.whenComplete(() {
        _pending.remove(request);
      });
    });
    return work.timeout(budget.remaining);
  }
}

Duration? _retryAfter(String? value) {
  if (value == null) return null;
  final n = int.tryParse(value);
  if (n != null && n >= 0) return Duration(seconds: n);
  try {
    final delay = HttpDate.parse(value).difference(DateTime.now().toUtc());
    return delay.isNegative ? Duration.zero : delay;
  } on Exception {
    return null;
  }
}

Future<List<int>> _send(FinancialRequest query) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    return await (() async {
      final request = await client.openUrl(
        query.form == null ? 'GET' : 'POST',
        query.uri,
      );
      request.headers.set(HttpHeaders.userAgentHeader, 'SmartFlow');
      if (query.accept case final accept?) {
        request.headers.set(HttpHeaders.acceptHeader, accept);
      }
      if (query.form case final form?) {
        request.headers.contentType = ContentType(
          'application',
          'x-www-form-urlencoded',
        );
        final encoded = ascii.encode(form);
        request.contentLength = encoded.length;
        request.add(encoded);
      }
      final response = await request.close();
      if (response.statusCode == 429) {
        throw SourceThrottled(
          _retryAfter(response.headers.value(HttpHeaders.retryAfterHeader)),
        );
      }
      if (response.statusCode != 200) {
        throw HttpException(
          'Financial data HTTP ${response.statusCode}',
          uri: query.uri,
        );
      }
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in response) {
        if (bytes.length + chunk.length > 4 * 1024 * 1024) {
          throw const FormatException('Financial data response too large');
        }
        bytes.add(chunk);
      }
      return bytes.takeBytes();
    })().timeout(const Duration(seconds: 15));
  } on HttpException catch (e) {
    if (QuotaGroup.forUri(query.uri) == QuotaGroup.eastmoneyQuotes &&
        e.message.toLowerCase().contains(
          'connection closed before full header',
        )) {
      throw const SourceThrottled();
    }
    rethrow;
  } finally {
    client.close(force: true);
  }
}
