import '../../../../../domain/investment/entity/investment_activity.dart';
import '../../../../../domain/investment/valobj/holding_key.dart';
import '../investment_holding_read_models.dart';

abstract interface class InvestmentHoldingQuerySource {
  Future<InvestmentHoldingSnapshot?> holdingSnapshot(HoldingKey key);
  Future<InvestmentActivity?> activity(String id);
  Stream<void> watchHoldingChanges(HoldingKey key);
}
