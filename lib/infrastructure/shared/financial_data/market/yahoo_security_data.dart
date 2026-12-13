import 'dart:convert';
import 'package:decimal/decimal.dart';
import '../../../../application/shared/financial_data/security_data.dart';
import '../financial_data_client.dart';

/// Overseas stock quotes use the same typed contract as mainland stocks.
class YahooSecurityData extends SecurityDataSource {
  YahooSecurityData({required this.getBytes});
  final FinancialReadBytes getBytes;
  @override
  DataProvider get provider => DataProvider.yahoo;

  @override
  Future<Observation<SecurityQuote<StockRef>>> getStockQuote(
    StockRef ref,
  ) async {
    final hk = ref.exchange == SecurityExchange.hkex;
    final us = const {
      SecurityExchange.nasdaq,
      SecurityExchange.nyse,
      SecurityExchange.amex,
    }.contains(ref.exchange);
    if (!hk && !us) return const Observation.unsupported();
    if (hk && !RegExp(r'^\d{5}$').hasMatch(ref.code) ||
        us && !RegExp(r'^[A-Z][A-Z0-9.\-]{0,14}$').hasMatch(ref.code)) {
      return const Observation.unsupported();
    }
    final symbol = hk
        ? '${int.parse(ref.code).toString().padLeft(4, '0')}.HK'
        : ref.code.replaceAll('.', '-');
    final root = jsonDecode(
      utf8.decode(
        await getBytes(
          Uri.https('query1.finance.yahoo.com', '/v8/finance/chart/$symbol', {
            'interval': '1d',
            'range': '1d',
          }),
        ),
      ),
    );
    final chart = root is Map ? root['chart'] : null;
    if (chart is! Map || chart['error'] != null || chart['result'] is! List) {
      throw const FormatException('Invalid overseas quote response');
    }
    final results = chart['result'] as List;
    if (results.isEmpty) return const Observation.absent();
    final data = results.first;
    final meta = data is Map ? data['meta'] : null;
    if (meta is! Map || meta['symbol'] != symbol) {
      throw const FormatException('Overseas identity mismatch');
    }
    final expected = switch (ref.exchange) {
      SecurityExchange.hkex => {'HKG'},
      SecurityExchange.nasdaq => {'NMS', 'NGM', 'NCM', 'NASDAQ'},
      SecurityExchange.nyse => {'NYQ', 'NYSE'},
      SecurityExchange.amex => {'ASE', 'AMEX'},
      _ => <String>{},
    };
    if (!expected.contains(meta['exchangeName'])) {
      throw const FormatException('Overseas exchange mismatch');
    }
    final latest = _price(meta['regularMarketPrice']);
    final previous = _price(
      meta['previousClose'] ?? meta['chartPreviousClose'],
    );
    if (latest == null && previous == null) {
      return const Observation.unavailable(reason: 'source_price_missing');
    }
    final seconds = meta['regularMarketTime'];
    final currency = meta['currency'];
    return Observation.found(
      SecurityQuote(
        ref: ref,
        lastPrice: latest,
        previousClose: previous,
        currency: currency is String && RegExp(r'^[A-Z]{3}$').hasMatch(currency)
            ? currency
            : null,
        time: seconds is int && seconds > 0 && seconds <= 253402300799
            ? (
                at: DateTime.fromMillisecondsSinceEpoch(
                  seconds * 1000,
                  isUtc: true,
                ),
                kind: QuoteTimeKind.snapshot,
              )
            : null,
      ),
    );
  }
}

String? _price(Object? value) {
  final price = Decimal.tryParse('$value');
  return price != null && price > Decimal.zero ? price.toString() : null;
}
