import '../../../../core/money/money.dart';
import '../../../../core/money/currency.dart';

sealed class AssetViewStatistics {
  const AssetViewStatistics({this.baseCurrency = ledgerBaseCurrency});
  final Currency baseCurrency;
}

class AssetViewValuation extends AssetViewStatistics {
  const AssetViewValuation({
    super.baseCurrency,
    required this.assets,
    required this.liabilities,
  });
  final Money assets;
  final Money liabilities;
  Money get netAssets => assets - liabilities;
}

class MissingAssetQuotes extends AssetViewStatistics {
  MissingAssetQuotes(Set<Currency> currencies, {required super.baseCurrency})
    : currencies = Set.unmodifiable(currencies);
  final Set<Currency> currencies;
}
