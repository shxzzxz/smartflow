import '../../../../../domain/investment/entity/investment_product.dart';

abstract interface class InvestmentProductQuerySource {
  Future<InvestmentProduct?> product(String id);
  Future<List<InvestmentProduct>> products();
}
