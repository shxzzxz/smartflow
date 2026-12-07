import '../../../../domain/analytics/entity/asset_view.dart';
import '../../../../core/money/booking_rates.dart';
import '../../../../core/money/currency.dart';
import '../../../../core/money/money.dart';
import '../../../shared/financial_data/cross_rate.dart';
import 'asset_view_read_models.dart';
import 'port/asset_view_query_source.dart';
import 'port/asset_view_metrics_source.dart';

abstract interface class AssetViewQueryService {
  Future<AssetView?> findView(String id);
  Future<List<AssetView>> findViews();
  Stream<List<AssetView>> watchViews();
  Stream<AssetViewStatistics> watchStatistics(AssetView view, DateTime asOf);
}

class AssetViewQueryServiceImpl implements AssetViewQueryService {
  const AssetViewQueryServiceImpl({
    required AssetViewQuerySource views,
    required AssetViewMetricsSource metrics,
    this.baseCurrency = ledgerBaseCurrency,
  }) : _views = views,
       _metrics = metrics;
  final AssetViewQuerySource _views;
  final AssetViewMetricsSource _metrics;
  final Currency baseCurrency;
  @override
  Future<AssetView?> findView(String id) => _views.findView(id);
  @override
  Future<List<AssetView>> findViews() => _views.findViews();
  @override
  Stream<List<AssetView>> watchViews() => _views.watchViews();
  @override
  Stream<AssetViewStatistics> watchStatistics(AssetView view, DateTime asOf) =>
      _metrics.watchValuationFacts().map((facts) => _value(view, asOf, facts));

  AssetViewStatistics _value(
    AssetView view,
    DateTime asOf,
    AssetViewValuationFacts facts,
  ) {
    var assets = Money.zero(baseCurrency),
        liabilities = Money.zero(baseCurrency);
    final missing = <Currency>{}, seen = <String>{};
    final accountIds = view.accountIds.toSet();
    for (final account in facts.accounts) {
      if (account.isArchived ||
          !accountIds.contains(account.id) ||
          !seen.add(account.id) ||
          account.balance.minorUnits == 0) {
        continue;
      }
      final currency = account.balance.currency;
      final quote = referenceRate(
        original: currency,
        base: baseCurrency,
        asOf: asOf,
        quotes: facts.quotes,
      );
      if (quote == null) {
        missing.add(currency);
        continue;
      }
      final value = BookingRates(baseCurrency, {
        currency: quote.rate,
      }).book(account.balance).baseAmount;
      if (account.isLiability) {
        liabilities += value;
      } else {
        assets += value;
      }
    }
    return missing.isEmpty
        ? AssetViewValuation(
            baseCurrency: baseCurrency,
            assets: assets,
            liabilities: liabilities,
          )
        : MissingAssetQuotes(missing, baseCurrency: baseCurrency);
  }
}
