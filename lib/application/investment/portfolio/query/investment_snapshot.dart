import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/valobj/holding_state.dart';
import '../../../../domain/investment/valobj/investment_account.dart';
import '../../platform/query/investment_platform_read_models.dart';

class InvestmentSnapshot {
  const InvestmentSnapshot({
    required this.platforms,
    required this.products,
    required this.holdings,
    required this.accounts,
  });
  final List<InvestmentPlatformSummary> platforms;
  final List<InvestmentProduct> products;
  final List<HoldingState> holdings;
  final List<InvestmentAccount> accounts;
}
