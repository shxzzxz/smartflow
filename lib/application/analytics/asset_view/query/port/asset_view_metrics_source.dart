import '../../../../../core/money/currency.dart';
import '../../../../../core/money/money.dart';
import '../../../../shared/financial_data/exchange_rate_app_service.dart';

class AssetViewAccountBalance {
  const AssetViewAccountBalance({
    required this.id,
    required this.balance,
    required this.isLiability,
    required this.isArchived,
  });
  final String id;
  final Money balance;
  final bool isLiability;
  final bool isArchived;
}

typedef AssetViewValuationFacts = ({
  List<AssetViewAccountBalance> accounts,
  Map<Currency, ExchangeQuote> quotes,
});

abstract interface class AssetViewMetricsSource {
  Stream<AssetViewValuationFacts> watchValuationFacts();
}
