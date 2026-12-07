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

  /// Values current account balances using quotes valid on [quoteDate].
  Stream<AssetViewStatistics> watchCurrentStatistics(
    AssetView view, {
    required DateTime quoteDate,
  });
}

class AssetViewQueryServiceImpl implements AssetViewQueryService {
  const AssetViewQueryServiceImpl({
    required AssetViewQuerySource views,
    required AssetViewMetricsSource metrics,
    required this.baseCurrency,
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
  Stream<AssetViewStatistics> watchCurrentStatistics(
    AssetView view, {
    required DateTime quoteDate,
  }) => _metrics.watchValuationFacts().map(
    (facts) => _value(view, quoteDate, facts),
  );

  AssetViewStatistics _value(
    AssetView view,
    DateTime quoteDate,
    AssetViewValuationFacts facts,
  ) {
    var assets = Money.zero(baseCurrency),
        liabilities = Money.zero(baseCurrency);
    final missing = <Currency>{}, seen = <String>{};
    final accountNetValues = <String, Money?>{};
    final accountIds = view.accountIds.toSet();
    for (final account in facts.accounts) {
      if (account.isArchived ||
          !accountIds.contains(account.id) ||
          !seen.add(account.id)) {
        continue;
      }
      if (account.balance.minorUnits == 0) {
        accountNetValues[account.id] = Money.zero(baseCurrency);
        continue;
      }
      final currency = account.balance.currency;
      final quote = referenceRate(
        original: currency,
        base: baseCurrency,
        asOf: quoteDate,
        quotes: facts.quotes,
      );
      if (quote == null) {
        missing.add(currency);
        accountNetValues[account.id] = null;
        continue;
      }
      final value = BookingRates(baseCurrency, {
        currency: quote.rate,
      }).book(account.balance).baseAmount;
      accountNetValues[account.id] = account.isLiability ? -value : value;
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
            accountNetValues: Map.unmodifiable(accountNetValues),
          )
        : MissingAssetQuotes(
            missing,
            baseCurrency: baseCurrency,
            accountNetValues: Map.unmodifiable(accountNetValues),
          );
  }
}
