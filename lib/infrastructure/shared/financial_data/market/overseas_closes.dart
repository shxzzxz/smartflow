import 'dart:convert';
import 'package:decimal/decimal.dart';
import 'security_quotes.dart';
import '../../../../application/shared/financial_data/market_sources.dart';

/// Only completed, unadjusted daily closes. A bar timestamp is the opening
/// instant; use the market-local calendar date, not the device timezone.
class OverseasCloses implements CloseSource {
  @override
  bool coversClose(String market) => market == 'hk' || market == 'us';
  OverseasCloses({required this.getBytes});
  final GetBytes getBytes;
  @override
  DataProvider get provider => DataProvider.yahoo;
  @override
  Future<List<DailyObservation>> dailyCloses(
    SecuritySymbol i,
    PriceDateRange range,
  ) async {
    if (i.market != 'us' && i.market != 'hk') return [];
    final symbol = i.market == 'us'
        ? i.code.replaceAll('.', '-')
        : '${int.parse(i.code).toString().padLeft(4, '0')}.HK';
    final response = jsonDecode(
      utf8.decode(
        await getBytes(
          Uri.https('query1.finance.yahoo.com', '/v8/finance/chart/$symbol', {
            'interval': '1d',
            'period1': '${range.start.millisecondsSinceEpoch ~/ 1000}',
            'period2':
                '${range.end.add(const Duration(days: 1)).millisecondsSinceEpoch ~/ 1000}',
          }),
        ),
      ),
    );
    final chart = response is Map ? response['chart'] : null;
    if (chart is! Map || chart['error'] != null || chart['result'] is! List) {
      throw const FormatException('境外证券报价不可用');
    }
    if ((chart['result'] as List).isEmpty) return [];
    final data = chart['result'][0];
    if (data is! Map || data['meta'] is! Map) {
      throw const FormatException('缺少境外证券标识');
    }
    final meta = data['meta'] as Map;
    if (meta['symbol'] != symbol ||
        meta['currency'] != (i.market == 'us' ? 'USD' : 'HKD')) {
      return [];
    }
    final times = data['timestamp'], quotes = data['indicators']?['quote'];
    if (times == null) return [];
    if (times is! List ||
        quotes is! List ||
        quotes.isEmpty ||
        quotes.first['close'] is! List) {
      throw const FormatException('无效的境外收盘价');
    }
    final closes = quotes.first['close'] as List;
    if (times.length != closes.length) {
      throw const FormatException('境外收盘价与日期不匹配');
    }
    final results = <DailyObservation>[];
    for (var k = 0; k < times.length; k++) {
      if (times[k] is! int || closes[k] == null) continue;
      final utc = DateTime.fromMillisecondsSinceEpoch(
        (times[k] as int) * 1000,
        isUtc: true,
      );
      // Regular US/HK opening times never cross midnight at these offsets.
      final local = utc.add(Duration(hours: i.market == 'hk' ? 8 : -5));
      final day = DateTime.utc(local.year, local.month, local.day),
          price = Decimal.tryParse('${closes[k]}');
      if (price != null &&
          price > Decimal.zero &&
          !day.isBefore(range.start) &&
          !day.isAfter(range.end)) {
        results.add((day: day, price: price));
      }
    }
    return results;
  }
}
