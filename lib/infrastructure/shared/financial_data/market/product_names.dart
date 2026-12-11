import '../../../../application/shared/financial_data/market.dart';
import '../../../../application/shared/financial_data/market_sources.dart';
import 'security_quotes.dart';

class FundProductNames implements ProductNameSource {
  FundProductNames(this._funds);
  final EastmoneyFundProfile _funds;
  @override
  DataProvider get provider => _funds.provider;
  @override
  bool coversNames(ProductMarket market) => market == ProductMarket.fund;
  @override
  Future<String?> lookupName(ProductMarket venue, String input) async {
    final code = input.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(code)) return null;
    return _funds.fundName(code);
  }
}

class SecurityProductNames implements ProductNameSource {
  SecurityProductNames(this._securities);
  final EastmoneyPrices _securities;
  @override
  DataProvider get provider => _securities.provider;
  @override
  bool coversNames(ProductMarket market) => market != ProductMarket.fund;
  @override
  Future<String?> lookupName(ProductMarket venue, String input) async {
    final code = input.trim().toUpperCase();
    final valid = switch (venue) {
      ProductMarket.mainland => RegExp(r'^[0123569]\d{5}$'),
      ProductMarket.hongKong => RegExp(r'^\d{5}$'),
      _ => RegExp(r'^[A-Z][A-Z0-9.-]{0,9}$'),
    };
    if (!valid.hasMatch(code)) return null;
    final ids = switch (venue) {
      ProductMarket.mainland => [RegExp(r'^[569]').hasMatch(code) ? '1' : '0'],
      ProductMarket.hongKong => ['116'],
      _ => ['105', '106', '107'],
    };
    for (final id in ids) {
      final name = await _securities.securityName(id, code);
      if (name != null) return name;
    }
    return null;
  }
}
