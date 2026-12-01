import 'dart:convert';
import '../../application/investment/investment_service.dart';
import '../../application/investment/product_names.dart';
import '../../application/investment/quote_query.dart';
import 'quote_sources.dart';

class MarketProductNames implements ProductNames {
  MarketProductNames(this.limiter, {this.getBytes = marketGet});
  final SourceLimiter limiter;
  final GetBytes getBytes;
  @override
  Future<String?> lookupProductName(InvestmentVenue venue, String input) async {
    final code = input.trim().toUpperCase();
    if (venue == InvestmentVenue.fund || venue == InvestmentVenue.exchange) {
      if (!RegExp(r'^\d{6}$').hasMatch(code)) return null;
      final profile = await limiter.run(
        'fund_profile',
        () => FundNavQuotes(getBytes: getBytes).profile(code),
      );
      return profile == null
          ? null
          : RegExp(r'var\s+fS_name\s*=\s*"([^"]+)"').firstMatch(profile)?[1];
    }
    final valid = switch (venue) {
      InvestmentVenue.mainland => RegExp(r'^(?:6\d{5}|[03]\d{5})$'),
      InvestmentVenue.hongKong => RegExp(r'^\d{5}$'),
      _ => RegExp(r'^[A-Z][A-Z0-9.-]{0,9}$'),
    };
    if (!valid.hasMatch(code)) return null;
    final ids = switch (venue) {
      InvestmentVenue.mainland => [code.startsWith('6') ? '1' : '0'],
      InvestmentVenue.hongKong => ['116'],
      _ => ['105', '106', '107'],
    };
    for (final id in ids) {
      final bytes = await limiter.run(
        'eastmoney_push2',
        () => getBytes(
          Uri.https('push2.eastmoney.com', '/api/qt/stock/get', {
            'secid': '$id.$code',
            'fields': 'f57,f58',
          }),
        ),
      );
      final json = jsonDecode(utf8.decode(bytes));
      final d = json is Map ? json['data'] : null;
      if (d is Map &&
          d['f57'] == code &&
          d['f58'] is String &&
          (d['f58'] as String).trim().isNotEmpty) {
        return d['f58'] as String;
      }
    }
    return null;
  }
}
