import '../investment_platform_read_models.dart';

abstract interface class InvestmentPlatformQuerySource {
  Future<List<InvestmentPlatformSummary>> platforms();
  Stream<void> watchPlatformChanges();
}
