import '../../../../domain/investment/entity/investment_activity.dart';
import '../../../../domain/investment/valobj/holding_key.dart';
import '../../../shared/query_streams.dart';
import '../../portfolio/query/investment_quote_coordinator.dart';
import 'investment_holding_read_models.dart';
import 'port/investment_holding_query_source.dart';

class InvestmentHoldingQueryService {
  const InvestmentHoldingQueryService({
    required this.source,
    required this.quotes,
  });
  final InvestmentHoldingQuerySource source;
  final InvestmentQuoteCoordinator quotes;

  Future<InvestmentActivity?> activity(String id) => source.activity(id);

  Future<InvestmentHoldingDetail?> read(HoldingKey key) async {
    final facts = await source.holdingSnapshot(key);
    if (facts == null) return null;
    return InvestmentHoldingDetail(
      platform: facts.platform,
      holding: quotes.valueHolding(
        facts.holding,
        facts.product,
        archived: facts.platform.archived || facts.holding.archived,
      ),
      activities: facts.activities,
    );
  }

  Stream<InvestmentHoldingDetail?> watch(HoldingKey key) =>
      switchMapStreams<void, InvestmentHoldingDetail?>(
        combineLatestStreams<Object?>([
          source.watchHoldingChanges(key).map((_) => null),
          quotes.watchChanges().map((_) => null),
        ]).map((_) {}),
        (_) => Stream.fromFuture(read(key)),
      );

  Future<void> refresh(HoldingKey key) async {
    final facts = await source.holdingSnapshot(key);
    await quotes.refresh([
      if (facts != null &&
          !facts.platform.archived &&
          !facts.holding.archived &&
          facts.holding.quantity != 0)
        (product: facts.product, venue: key.venue),
    ]);
  }
}
