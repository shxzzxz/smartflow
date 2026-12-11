import '../../../shared/query_streams.dart';
import 'investment_platform_read_models.dart';
import 'port/investment_platform_query_source.dart';

class InvestmentPlatformQueryService {
  const InvestmentPlatformQueryService(this.source);
  final InvestmentPlatformQuerySource source;

  Future<List<InvestmentPlatformSummary>> read() => source.platforms();
  Stream<List<InvestmentPlatformSummary>> watch() =>
      switchMapStreams<void, List<InvestmentPlatformSummary>>(
        source.watchPlatformChanges(),
        (_) => Stream.fromFuture(read()),
      );
}
