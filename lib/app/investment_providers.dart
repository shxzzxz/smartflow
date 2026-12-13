import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/investment/investment_api.dart';
import '../infrastructure/database/database_provider.dart';
import '../infrastructure/investment/drift_investment_repository.dart';
import '../infrastructure/investment/ledger_investment_adapter.dart';
import '../application/investment/portfolio/query/investment_quote_coordinator.dart';
import 'financial_data_providers.dart';
import 'ledger_configuration_provider.dart';
import 'provider.dart';

final _investmentRepositoryProvider = Provider(
  (ref) => DriftInvestmentRepository(ref.watch(appDatabaseProvider)),
);
final _investmentLedgerProvider = Provider(
  (ref) => LedgerInvestmentAdapter(
    accounts: ref.watch(accountQueryServiceProvider),
    books: ref.watch(bookQueryServiceProvider),
    accountCommands: ref.watch(accountAppServiceProvider),
    assetAccounts: ref.watch(assetViewAccountAppServiceProvider),
    posting: ref.watch(transactionPostingAppServiceProvider),
    editing: ref.watch(transactionEditAppServiceProvider),
  ),
);

final investmentPlatformAppServiceProvider = Provider(
  (ref) => InvestmentPlatformAppService(
    repository: ref.watch(_investmentRepositoryProvider),
    ledger: ref.watch(_investmentLedgerProvider),
    runner: ref.watch(transactionRunnerProvider),
    ids: ref.watch(idGeneratorProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  ),
);

final investmentProductAppServiceProvider = Provider(
  (ref) => InvestmentProductAppService(
    repository: ref.watch(_investmentRepositoryProvider),
    runner: ref.watch(transactionRunnerProvider),
  ),
);

final investmentHoldingAppServiceProvider = Provider(
  (ref) => InvestmentHoldingAppService(
    repository: ref.watch(_investmentRepositoryProvider),
    projectionStore: ref.watch(_investmentRepositoryProvider),
    ledger: ref.watch(_investmentLedgerProvider),
    runner: ref.watch(transactionRunnerProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  ),
);

final _investmentQuotesProvider = Provider((ref) {
  final quotes = InvestmentQuoteCoordinator(
    securityData: ref.watch(marketDataAppServiceProvider),
    exchange: ref.watch(exchangeRateAppServiceProvider),
  );
  ref.onDispose(quotes.dispose);
  return quotes;
});

final investmentPortfolioQueryServiceProvider = Provider(
  (ref) => InvestmentPortfolioQueryService(
    repository: ref.watch(_investmentRepositoryProvider),
    quotes: ref.watch(_investmentQuotesProvider),
    exchange: ref.watch(exchangeRateAppServiceProvider),
    baseCurrency: ref.watch(ledgerBaseCurrencyProvider),
  ),
);

final investmentHoldingQueryServiceProvider = Provider(
  (ref) => InvestmentHoldingQueryService(
    source: ref.watch(_investmentRepositoryProvider),
    quotes: ref.watch(_investmentQuotesProvider),
  ),
);

final investmentPlatformQueryServiceProvider = Provider(
  (ref) =>
      InvestmentPlatformQueryService(ref.watch(_investmentRepositoryProvider)),
);
final investmentProductQueryServiceProvider = Provider(
  (ref) =>
      InvestmentProductQueryService(ref.watch(_investmentRepositoryProvider)),
);
final investmentFormQueryServiceProvider = Provider(
  (ref) => InvestmentFormQueryService(ref.watch(_investmentRepositoryProvider)),
);
