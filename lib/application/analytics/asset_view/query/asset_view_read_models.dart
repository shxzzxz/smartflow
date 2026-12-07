import '../../../../core/money/money.dart';
import '../../../../core/money/currency.dart';

sealed class AssetViewStatistics {
  const AssetViewStatistics({
    required this.baseCurrency,
    this.accountNetValues = const {},
  });
  final Currency baseCurrency;

  /// Rounded current values in the base currency; liabilities carry a minus
  /// sign. A null value means the account is missing a reference quote.
  final Map<String, Money?> accountNetValues;

  Money? netValueForAccounts(Iterable<String> accountIds) {
    var total = Money.zero(baseCurrency);
    for (final id in accountIds.toSet()) {
      final value = accountNetValues[id];
      if (value == null) return null;
      total += value;
    }
    return total;
  }
}

class AssetViewValuation extends AssetViewStatistics {
  const AssetViewValuation({
    required super.baseCurrency,
    required this.assets,
    required this.liabilities,
    super.accountNetValues,
  });
  final Money assets;
  final Money liabilities;
  Money get netAssets => assets - liabilities;
}

class MissingAssetQuotes extends AssetViewStatistics {
  MissingAssetQuotes(
    Set<Currency> currencies, {
    required super.baseCurrency,
    super.accountNetValues,
  }) : currencies = Set.unmodifiable(currencies);
  final Set<Currency> currencies;
}
