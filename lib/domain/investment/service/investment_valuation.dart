import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';
import '../../../core/money/money.dart';
import '../entity/investment_product.dart';
import '../valobj/holding_state.dart';
import '../valobj/investment_account.dart';

/// Holding value and available cash from investment facts.
class InvestmentValuation {
  const InvestmentValuation();

  Money? value(
    HoldingState holding,
    InvestmentProduct product,
    Decimal? price,
  ) => holding.quantity == 0
      ? Money.zero(product.currency)
      : price == null
      ? null
      : Money.fromExactMinor(
          (price.toRational() *
                  Rational.fromInt(holding.quantity) *
                  Rational.fromInt(product.currency.scale) /
                  Rational.fromInt(1000000))
              .round(),
          product.currency,
        );

  Money cash(
    InvestmentAccount account,
    Iterable<HoldingState> holdings,
    Iterable<InvestmentProduct> products,
  ) {
    final currencies = {
      for (final product in products) product.id: product.currency,
    };
    final cost = holdings
        .where(
          (h) =>
              h.key.platformId == account.platformId &&
              currencies[h.key.productId] == account.currency,
        )
        .fold<int>(0, (sum, h) => sum + h.cost);
    return account.balance -
        Money(minorUnits: cost, currency: account.currency);
  }
}
