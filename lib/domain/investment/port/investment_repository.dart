import '../entity/investment_activity.dart';
import '../entity/investment_holding.dart';
import '../entity/investment_platform.dart';
import '../entity/investment_product.dart';
import '../valobj/holding_key.dart';
import '../valobj/investment_enum.dart';
import '../../../core/money/currency.dart';

abstract interface class InvestmentRepository {
  Future<InvestmentPlatform?> platform(String id);
  Future<void> savePlatform(InvestmentPlatform platform);
  Future<String?> platformForAccount(String accountId);
  Future<InvestmentProduct?> product(String id);
  Future<InvestmentProduct?> findProduct(
    String code,
    Currency currency,
    InvestmentProductKind kind, {
    SecurityExchange? exchange,
  });
  Future<void> saveProduct(InvestmentProduct product);
  Future<InvestmentHolding> holding(HoldingKey key);
  Future<void> saveHolding(InvestmentHolding holding);
  Future<InvestmentActivity?> activity(String id);
}
