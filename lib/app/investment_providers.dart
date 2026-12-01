import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../application/investment/investment_service.dart';
import '../application/investment/holding_valuation.dart';
import '../application/investment/quote_query.dart';
import '../application/investment/product_names.dart';
import '../infrastructure/investment/product_names.dart';
import '../infrastructure/database/database_provider.dart';
import '../infrastructure/investment/drift_investment_service.dart';
import '../infrastructure/investment/quote_sources.dart';
import 'provider.dart';

final investmentServiceProvider = Provider<InvestmentService>(
  (ref) => PortfolioService(
    DriftInvestmentStore(
      ref.watch(appDatabaseProvider),
      ref.watch(transactionPostingAppServiceProvider),
      ref.watch(transactionEditAppServiceProvider),
    ),
    ref.watch(transactionRunnerProvider),
  ),
);
final productNamesProvider = Provider<ProductNames>(
  (ref) => MarketProductNames(ref.watch(quoteQueryProvider).limiter),
);
final quoteQueryProvider = Provider<QuoteQuery>(
  (ref) => QuoteQuery([EastmoneyQuotes(), TencentQuotes(), FundNavQuotes()]),
);
final investmentAccountProvider = StreamProvider.autoDispose
    .family<InvestmentAccountData, String>(
      (ref, id) => ref.watch(investmentServiceProvider).watch(id),
    );
final investmentValuationsProvider = Provider(
  (ref) => InvestmentValuations(
    ref.watch(quoteQueryProvider),
    (id) => ref.read(investmentAccountProvider(id).future),
  ),
);
