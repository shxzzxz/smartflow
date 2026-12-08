import '../../../application/analytics/asset_view/query/port/asset_view_metrics_source.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../application/shared/query_streams.dart';
import '../../../application/shared/financial_data/exchange_rate_app_service.dart';

class LedgerAssetViewMetricsSource implements AssetViewMetricsSource {
  const LedgerAssetViewMetricsSource(this._accounts, this._rates);
  final AccountQueryService _accounts;
  final ExchangeRateAppService _rates;
  @override
  Stream<AssetViewValuationFacts> watchValuationFacts() => switchMapStreams(
    _accounts.watchAccounts({AccountType.asset, AccountType.liability}),
    (accounts) => _rates.watchLocal().map(
      (snapshot) => (
        accounts: List.unmodifiable([
          for (final account in accounts)
            AssetViewAccountBalance(
              id: account.id,
              balance: account.balance,
              isLiability: account.type == AccountType.liability,
              isArchived: account.isArchived,
            ),
        ]),
        quotes: snapshot.quotes,
      ),
    ),
  );
}
