import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../entity/investment_product.dart';
import '../valobj/holding_state.dart';
import '../valobj/investment_account.dart';
import '../valobj/investment_enum.dart';

/// Price eligibility and valuation rules, independent of data providers/cache.
class InvestmentValuation {
  const InvestmentValuation();

  DateTime marketDay(DateTime now) {
    final cn = now.toUtc().add(const Duration(hours: 8));
    return DateTime.utc(cn.year, cn.month, cn.day);
  }

  bool usesLatestTrade(InvestmentMarket market, DateTime now) {
    final cn = now.toUtc().add(const Duration(hours: 8));
    final minutes = cn.hour * 60 + cn.minute;
    return _mainland(market) &&
        cn.weekday <= 5 &&
        (minutes >= 570 && minutes < 690 || minutes >= 780 && minutes < 900);
  }

  DateTime closeThrough(InvestmentMarket market, DateTime now) {
    final cn = now.toUtc().add(const Duration(hours: 8));
    final day = marketDay(now);
    return _mainland(market) && cn.hour * 60 + cn.minute < 900
        ? day.subtract(const Duration(days: 1))
        : day;
  }

  bool accepts({
    required Decimal price,
    required Currency currency,
    required DateTime time,
    required InvestmentProduct product,
    required DateTime now,
  }) =>
      currency == product.currency &&
      price > Decimal.zero &&
      !time.isAfter(now);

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

  bool _mainland(InvestmentMarket market) =>
      market == InvestmentMarket.sh || market == InvestmentMarket.sz;
}

/// The product model stores its code, category and currency. Market data
/// routing derives the quote venue from those facts and the holding method.
InvestmentMarket? investmentMarketForHolding(
  InvestmentProduct product,
  HoldingVenue venue,
) {
  if (product.kind == InvestmentProductKind.fund &&
      venue == HoldingVenue.offExchange) {
    return InvestmentMarket.fund;
  }
  if (product.currency == Currency.hkd) return InvestmentMarket.hk;
  if (product.currency == Currency.usd) return InvestmentMarket.us;
  if (product.currency != Currency.cny) return null;
  final code = product.code;
  if (RegExp(r'^(5|6|9)').hasMatch(code)) return InvestmentMarket.sh;
  if (RegExp(r'^(0|1|2|3)').hasMatch(code)) return InvestmentMarket.sz;
  return null;
}
