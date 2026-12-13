import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:decimal/decimal.dart';

import '../../../../application/shared/financial_data/security_data.dart';
import '../financial_data_client.dart' show FinancialReadBytes;

class TencentSecurityData extends SecurityDataSource {
  TencentSecurityData({required this.getBytes});
  final FinancialReadBytes getBytes;
  static const _batchSize = 50;
  var _batch = <SecurityRef, Completer<List<String>?>>{};

  @override
  DataProvider get provider => DataProvider.tencent;

  @override
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(StockRef ref) =>
      _quote(ref);

  @override
  Future<Observation<SecurityQuote<ExchangeFundRef>>> getExchangeFundQuote(
    ExchangeFundRef ref,
  ) => _quote(ref);

  Future<Observation<SecurityQuote<R>>> _quote<R extends SecurityRef>(
    R ref,
  ) async {
    if (!RegExp(r'^\d{6}$').hasMatch(ref.code) ||
        ref.exchange != SecurityExchange.sse &&
            ref.exchange != SecurityExchange.szse) {
      return const Observation.unsupported();
    }
    final fields = await _read(ref);
    if (fields == null) return const Observation.absent();
    if (fields.length < 5 || fields[2] != ref.code) {
      throw const FormatException('Stock identity mismatch');
    }
    final last = _decimal(fields[3], positive: true);
    final previous = _decimal(fields[4], positive: true);
    if (last == null && previous == null) {
      return const Observation.unavailable(reason: 'source_price_missing');
    }
    final volume = fields.length > 6 ? _decimal(fields[6]) : null;
    return Observation.found(
      SecurityQuote(
        ref: ref,
        lastPrice: last,
        previousClose: previous,
        open: fields.length > 5 ? _decimal(fields[5], positive: true) : null,
        volume: volume == null
            ? null
            : (value: volume, unit: VolumeUnit.sourceUnit),
        time: fields.length > 30 ? _snapshotTime(fields[30]) : null,
      ),
    );
  }

  Future<List<String>?> _read(SecurityRef ref) {
    if (_batch.isEmpty) scheduleMicrotask(_flush);
    return _batch.putIfAbsent(ref, Completer<List<String>?>.new).future;
  }

  void _flush() {
    final batch = _batch;
    _batch = {};
    final refs = batch.keys.toList();
    for (var start = 0; start < refs.length; start += _batchSize) {
      final chunk = refs.sublist(
        start,
        math.min(start + _batchSize, refs.length),
      );
      Future.sync(() => _fetch(chunk)).then(
        (rows) {
          for (final ref in chunk) {
            batch[ref]!.complete(rows[_symbol(ref)]);
          }
        },
        onError: (Object error, StackTrace stack) {
          for (final ref in chunk) {
            batch[ref]!.completeError(error, stack);
          }
        },
      );
    }
  }

  String _symbol(SecurityRef ref) =>
      '${ref.exchange == SecurityExchange.sse ? 'sh' : 'sz'}${ref.code}';

  Future<Map<String, List<String>>> _fetch(List<SecurityRef> refs) async {
    final symbols = refs.map(_symbol).toSet();
    // Names are GBK-encoded, but the quote fields consumed here are all ASCII.
    final text = latin1.decode(
      await getBytes(Uri.https('qt.gtimg.cn', '/', {'q': symbols.join(',')})),
    );
    final matches = RegExp(r'v_(\w+)="([^"]*)"').allMatches(text);
    if (matches.isEmpty) throw const FormatException('Missing quote data');
    final result = <String, List<String>>{};
    for (final match in matches) {
      final symbol = match[1]!;
      if (!symbols.contains(symbol) || match[2]!.isEmpty) continue;
      if (result.containsKey(symbol)) {
        throw const FormatException('Duplicate quote data');
      }
      result[symbol] = match[2]!.split('~');
    }
    return result;
  }
}

String? _decimal(String value, {bool positive = false}) {
  final parsed = Decimal.tryParse(value);
  if (parsed == null ||
      (positive ? parsed <= Decimal.zero : parsed < Decimal.zero)) {
    return null;
  }
  return parsed.toString();
}

QuoteTime? _snapshotTime(String value) {
  if (!RegExp(r'^\d{14}$').hasMatch(value)) return null;
  final date = DateTime.tryParse(
    '${value.substring(0, 4)}-${value.substring(4, 6)}-${value.substring(6, 8)}'
    'T${value.substring(8, 10)}:${value.substring(10, 12)}:${value.substring(12)}+08:00',
  );
  if (date == null) return null;
  final local = date.toUtc().add(const Duration(hours: 8));
  final normalized = local
      .toIso8601String()
      .substring(0, 19)
      .replaceAll(RegExp(r'[-T:]'), '');
  if (normalized != value) return null;
  // The source timestamp describes a quote update, not a verified last trade.
  return (at: date.toUtc(), kind: QuoteTimeKind.snapshot);
}
