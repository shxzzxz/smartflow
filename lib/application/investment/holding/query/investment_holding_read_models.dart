import '../../../../core/money/money.dart';
import '../../../../core/money/currency.dart';
import '../../../../domain/investment/entity/investment_activity.dart';
import '../../../../domain/investment/entity/investment_product.dart';
import '../../../../domain/investment/valobj/holding_state.dart';
import 'package:decimal/decimal.dart';
import '../../../shared/financial_data/security_data.dart';
import '../../platform/query/investment_platform_read_models.dart';

class InvestmentQuote {
  const InvestmentQuote(this.price, this.basis);
  final ({
    Decimal price,
    Currency currency,
    DateTime? time,
    DataProvider source,
  })
  price;
  final String basis;
}

class ValuedHolding {
  const ValuedHolding({
    required this.holding,
    required this.product,
    required this.archived,
    required this.quote,
    required this.value,
    required this.quoteFailed,
  });
  final HoldingState holding;
  final InvestmentProduct product;
  final bool archived;
  final InvestmentQuote? quote;
  final Money? value;
  final bool quoteFailed;
  Money get cost => Money(minorUnits: holding.cost, currency: product.currency);
  Money? get profit => value == null ? null : value! - cost;
}

class InvestmentHoldingSnapshot {
  const InvestmentHoldingSnapshot({
    required this.platform,
    required this.holding,
    required this.product,
    required this.activities,
  });
  final InvestmentPlatformSummary platform;
  final HoldingState holding;
  final InvestmentProduct product;
  final List<InvestmentActivity> activities;
}

class InvestmentHoldingDetail {
  const InvestmentHoldingDetail({
    required this.platform,
    required this.holding,
    required this.activities,
  });
  final InvestmentPlatformSummary platform;
  final ValuedHolding holding;
  final List<InvestmentActivity> activities;
}
