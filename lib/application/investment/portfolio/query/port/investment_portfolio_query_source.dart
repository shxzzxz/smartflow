import '../investment_snapshot.dart';

abstract interface class InvestmentPortfolioQuerySource {
  Future<InvestmentSnapshot> snapshot();
  Stream<void> watchChanges();
}
