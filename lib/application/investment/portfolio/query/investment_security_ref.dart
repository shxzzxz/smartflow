import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';
import '../../../shared/financial_data/security_data.dart';

SecurityRef? investmentSecurityRef(
  InvestmentProduct product,
  HoldingVenue venue,
) {
  if (product.kind == InvestmentProductKind.fund &&
      venue == HoldingVenue.offExchange) {
    return OffExchangeFundRef(code: product.code);
  }
  final exchange = product.exchange;
  if (exchange == null) return null;
  return product.kind == InvestmentProductKind.stock
      ? StockRef(code: product.code, exchange: exchange)
      : ExchangeFundRef(code: product.code, exchange: exchange);
}
