import 'package:rational/rational.dart';
import '../../../core/money/money.dart';
import '../entity/investment_product.dart';
import '../entity/investment_activity.dart';
import '../valobj/holding_key.dart';
import '../valobj/holding_state.dart';
import '../valobj/investment_enum.dart';
import '../valobj/investment_error_code.dart';
import '../valobj/investment_oversell_exception.dart';

typedef InvestmentCostResult = ({
  HoldingState holding,
  List<InvestmentActivity> activities,
});

/// A single cost model for all markets and venues. No cash-solvency constraint.
class InvestmentCost {
  const InvestmentCost();

  InvestmentCostResult replay(
    InvestmentProduct product,
    HoldingKey key,
    Iterable<InvestmentActivity> facts,
  ) {
    final ordered = facts.toList()..sort(compare);
    if (ordered.isEmpty ||
        ordered.first.kind != InvestmentActivityKind.opening ||
        ordered.where((a) => a.kind == InvestmentActivityKind.opening).length !=
            1) {
      invalidInvestment('持仓必须有唯一的期初记录，后续活动不能早于期初。');
    }
    var state = HoldingState(key);
    final results = <InvestmentActivity>[];
    for (final activity in ordered) {
      validate(product, activity);
      if (activity.key != key) invalidInvestment();
      final next = apply(state, activity);
      state = next.holding;
      results.add(activity.withResult(carriedCost: next.carriedCost));
    }
    return (holding: state, activities: List.unmodifiable(results));
  }

  static int compare(InvestmentActivity a, InvestmentActivity b) {
    final time = a.occurredAt.compareTo(b.occurredAt);
    return time == 0 ? a.id.compareTo(b.id) : time;
  }

  void validate(InvestmentProduct product, InvestmentActivity a) {
    if (a.amount.currency != product.currency ||
        a.fee.currency != product.currency ||
        a.quantity < 0 ||
        a.amount.minorUnits < 0 ||
        a.fee.minorUnits < 0 ||
        a.bookId.isEmpty ||
        a.id.isEmpty) {
      invalidInvestment();
    }
    if (!a.rates.rates.containsKey(product.currency)) {
      invalidInvestment('请确认产品币种的入账汇率。');
    }
    final stock = product.kind == InvestmentProductKind.stock;
    if ((stock && a.key.venue != HoldingVenue.exchange) ||
        (a.key.venue == HoldingVenue.offExchange &&
            product.kind != InvestmentProductKind.fund) ||
        ((a.kind == InvestmentActivityKind.rights ||
                a.kind == InvestmentActivityKind.bonus) &&
            !stock)) {
      invalidInvestment('该产品不支持此持有方式或活动。');
    }
    switch (a.kind) {
      case InvestmentActivityKind.opening:
        if (a.quantity == 0 && a.amount.minorUnits != 0 ||
            a.fee.minorUnits != 0) {
          invalidInvestment();
        }
      case InvestmentActivityKind.buy:
      case InvestmentActivityKind.sell:
      case InvestmentActivityKind.rights:
        if (a.quantity <= 0 || a.amount.minorUnits <= 0) invalidInvestment();
      case InvestmentActivityKind.bonus:
        if (a.quantity <= 0 ||
            a.amount.minorUnits != 0 ||
            a.fee.minorUnits != 0) {
          invalidInvestment();
        }
      case InvestmentActivityKind.dividend:
        if (a.quantity != 0 ||
            a.amount.minorUnits <= 0 ||
            a.fee.minorUnits > a.amount.minorUnits) {
          invalidInvestment();
        }
      case InvestmentActivityKind.fee:
        if (a.quantity != 0 ||
            a.amount.minorUnits <= 0 ||
            a.fee.minorUnits != 0) {
          invalidInvestment();
        }
    }
    final s = a.settlement;
    if (s != null) {
      if (a.kind != InvestmentActivityKind.buy &&
              a.kind != InvestmentActivityKind.sell ||
          s.platformAmount.currency != product.currency ||
          s.platformAmount.minorUnits <= 0 ||
          s.externalAmount.minorUnits <= 0 ||
          s.rates.baseCurrency != a.rates.baseCurrency) {
        invalidInvestment();
      }
      if (!s.rates.rates.containsKey(product.currency) ||
          !s.rates.rates.containsKey(s.externalAmount.currency)) {
        invalidInvestment('请确认结算两侧币种的入账汇率。');
      }
      if (s.rates.rateFor(product.currency) !=
          a.rates.rateFor(product.currency)) {
        invalidInvestment('成交费用与资金结算须使用相同的确认汇率。');
      }
      s.rates.rateFor(s.externalAmount.currency);
      if (s.externalAmount.currency == product.currency &&
          s.externalAmount != s.platformAmount) {
        invalidInvestment('同币转账两侧本金必须相等。');
      }
    }
  }

  ({HoldingState holding, int carriedCost}) apply(
    HoldingState before,
    InvestmentActivity a,
  ) {
    var quantity = before.quantity;
    var cost = before.cost;
    var carried = 0;
    switch (a.kind) {
      case InvestmentActivityKind.opening:
        quantity = a.quantity;
        cost = a.amount.minorUnits;
      case InvestmentActivityKind.buy:
      case InvestmentActivityKind.rights:
        quantity = _checked(BigInt.from(quantity) + BigInt.from(a.quantity));
        cost = (Money(minorUnits: cost, currency: a.amount.currency) + a.amount)
            .minorUnits;
      case InvestmentActivityKind.sell:
        if (a.quantity > quantity) {
          throw InvestmentOversellException(a, a.quantity - quantity);
        }
        carried = a.quantity == quantity
            ? cost
            : _checked(
                Rational(
                  BigInt.from(cost) * BigInt.from(a.quantity),
                  BigInt.from(quantity),
                ).round(),
              );
        quantity -= a.quantity;
        cost -= carried;
      case InvestmentActivityKind.bonus:
        quantity = _checked(BigInt.from(quantity) + BigInt.from(a.quantity));
      case InvestmentActivityKind.dividend:
      case InvestmentActivityKind.fee:
        break;
    }
    return (
      holding: HoldingState(
        before.key,
        quantity: quantity,
        cost: cost,
        archived: before.archived,
      ),
      carriedCost: carried,
    );
  }

  int _checked(BigInt value) {
    final n = value.toInt();
    if (BigInt.from(n) != value) invalidInvestment('数量或成本超出范围。');
    return n;
  }
}
