import 'package:rational/rational.dart';
import '../../../application/investment/investment_query_api.dart';

String investmentCostPrice(ValuedHolding holding) =>
    holding.holding.quantity == 0
    ? '—'
    : (holding.cost.major.toRational() *
              Rational.fromInt(1000000) /
              Rational.fromInt(holding.holding.quantity))
          .toDouble()
          .toStringAsFixed(6);
