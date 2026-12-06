import '../../../application/analytics/asset_view/query/asset_view_read_models.dart';
import '../../../application/analytics/asset_view/query/port/asset_view_metrics_source.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../application/shared/query_streams.dart';
import '../../../application/shared/financial_data/exchange_rate_app_service.dart';
import '../../../application/shared/financial_data/cross_rate.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';

class LedgerAssetViewMetricsSource implements AssetViewMetricsSource {
  const LedgerAssetViewMetricsSource(
    this._accounts,
    this._rates, {
    this.baseCurrency = ledgerBaseCurrency,
  });
  final AccountQueryService _accounts;
  final ExchangeRateAppService _rates;
  final Currency baseCurrency;
  @override
  Stream<AssetViewStatistics> watchStatistics({
    required DateTime asOf,
    required Set<String>? accountIds,
  }) => switchMapStreams(
    _accounts.watchAccounts({AccountType.asset, AccountType.liability}),
    (accounts) => _rates.watchLocal().map((snapshot) {
      var assets = Money.zero(baseCurrency),
          liabilities = Money.zero(baseCurrency);
      final missing = <Currency>{}, seen = <String>{};
      for (final a in accounts) {
        if (a.isArchived ||
            (accountIds != null && !accountIds.contains(a.id)) ||
            !seen.add(a.id) ||
            a.balance.minorUnits == 0) {
          continue;
        }
        final c = a.balance.currency;
        final quote = referenceRate(
          original: c,
          base: baseCurrency,
          asOf: asOf,
          quotes: snapshot.quotes,
        );
        if (quote == null) {
          missing.add(c);
          continue;
        }
        final value = BookingRates(baseCurrency, {
          c: quote.rate,
        }).book(a.balance).baseAmount;
        if (a.type == AccountType.asset) {
          assets += value;
        } else {
          liabilities += value;
        }
      }
      return missing.isEmpty
          ? AssetViewValuation(
              baseCurrency: baseCurrency,
              assets: assets,
              liabilities: liabilities,
            )
          : MissingAssetQuotes(missing, baseCurrency: baseCurrency);
    }),
  );
}
