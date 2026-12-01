import '../../domain/investment/portfolio.dart';

abstract interface class ProductNames {
  Future<String?> lookupProductName(InvestmentVenue venue, String code);
}
