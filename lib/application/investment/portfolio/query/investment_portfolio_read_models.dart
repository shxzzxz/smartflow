import '../../../../core/money/money.dart';
import '../../../../core/money/currency.dart';
import '../../holding/query/investment_holding_read_models.dart';
import 'investment_snapshot.dart';

class InvestmentPortfolio {
  const InvestmentPortfolio({
    required this.snapshot,
    required this.holdings,
    required this.cashByAccount,
    required this.totals,
    required this.baseTotal,
    required this.platformMarketValues,
    required this.archivedPlatformMarketValues,
  });
  final InvestmentSnapshot snapshot;
  final List<ValuedHolding> holdings;
  final Map<String, Money> cashByAccount;
  final Map<Currency, Money?> totals;
  final Money? baseTotal;

  /// Holding market values in the base currency, excluding platform cash.
  final Map<String, Money?> platformMarketValues;
  final Map<String, Money?> archivedPlatformMarketValues;
}
