import '../../../../domain/investment/entity/investment_product.dart';
import 'port/investment_product_query_source.dart';

class InvestmentProductQueryService {
  const InvestmentProductQueryService(this.source);
  final InvestmentProductQuerySource source;
  Future<InvestmentProduct?> product(String id) => source.product(id);
  Future<List<InvestmentProduct>> products() => source.products();
}
