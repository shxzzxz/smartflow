import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/domain/investment/service/investment_cost.dart';
import 'package:smartflow/domain/investment/valobj/investment_enum.dart';
import 'package:smartflow/domain/investment/entity/investment_activity.dart';
import 'package:smartflow/domain/investment/entity/investment_product.dart';

void main() {
  for (final scenario in [
    (
      exchange: SecurityExchange.sse,
      kind: InvestmentProductKind.stock,
      venue: HoldingVenue.exchange,
      currency: Currency.cny,
    ),
    (
      exchange: SecurityExchange.szse,
      kind: InvestmentProductKind.stock,
      venue: HoldingVenue.exchange,
      currency: Currency.cny,
    ),
    (
      exchange: SecurityExchange.hkex,
      kind: InvestmentProductKind.stock,
      venue: HoldingVenue.exchange,
      currency: Currency.hkd,
    ),
    (
      exchange: SecurityExchange.nasdaq,
      kind: InvestmentProductKind.stock,
      venue: HoldingVenue.exchange,
      currency: Currency.usd,
    ),
    (
      exchange: SecurityExchange.sse,
      kind: InvestmentProductKind.fund,
      venue: HoldingVenue.exchange,
      currency: Currency.cny,
    ),
    (
      exchange: null,
      kind: InvestmentProductKind.fund,
      venue: HoldingVenue.offExchange,
      currency: Currency.cny,
    ),
  ]) {
    test(
      'moving weighted average ${scenario.exchange} ${scenario.kind} ${scenario.venue}',
      () {
        final p = InvestmentProduct(
          id: 'p',
          code: 'TEST',
          name: '测试',
          currency: scenario.currency,
          kind: scenario.kind,
          exchange: scenario.exchange,
        );
        final key = (
          platformId: 'platform',
          productId: 'p',
          venue: scenario.venue,
        );
        InvestmentActivity fact(
          String id,
          InvestmentActivityKind kind,
          int quantity,
          int amount,
        ) => InvestmentActivity(
          id: id,
          key: key,
          bookId: 'b',
          kind: kind,
          occurredAt: DateTime(2026, 1, 1),
          quantity: quantity * 1000000,
          amount: Money(minorUnits: amount, currency: scenario.currency),
          fee: Money.zero(scenario.currency),
          rates: BookingRates(Currency.cny, {
            scenario.currency: BookingRates.decodeRate('1'),
          }),
        );
        final facts = [
          fact('a', InvestmentActivityKind.opening, 0, 0),
          fact('b', InvestmentActivityKind.buy, 100, 100000),
          fact('c', InvestmentActivityKind.buy, 100, 200000),
          fact('d', InvestmentActivityKind.sell, 100, 180000),
        ];
        final result = const InvestmentCost().replay(p, key, facts.reversed);
        expect(result.holding.quantity, 100000000);
        expect(result.holding.cost, 150000);
        expect(result.activities.last.carriedCost, 150000);
        final closed = const InvestmentCost().replay(p, key, [
          ...facts,
          fact('e', InvestmentActivityKind.sell, 100, 200000),
        ]);
        expect((closed.holding.quantity, closed.holding.cost), (0, 0));
      },
    );
  }
  test('partial sales round in minor units, closing consumes residual', () {
    const p = InvestmentProduct(
      id: 'p',
      code: 'TEST',
      name: '测试',
      currency: Currency.cny,
      kind: InvestmentProductKind.stock,
    );
    const key = (
      platformId: 'platform',
      productId: 'p',
      venue: HoldingVenue.exchange,
    );
    InvestmentActivity fact(
      String id,
      InvestmentActivityKind kind,
      int q,
      int amount,
    ) => InvestmentActivity(
      id: id,
      key: key,
      bookId: 'b',
      kind: kind,
      occurredAt: DateTime(2026),
      quantity: q,
      amount: Money(minorUnits: amount, currency: Currency.cny),
      fee: Money.zero(Currency.cny),
      rates: BookingRates.baseOnly(Currency.cny),
    );
    final result = const InvestmentCost().replay(p, key, [
      fact('0', InvestmentActivityKind.opening, 3, 100),
      fact('1', InvestmentActivityKind.sell, 1, 40),
      fact('2', InvestmentActivityKind.sell, 1, 40),
      fact('3', InvestmentActivityKind.sell, 1, 40),
    ]);
    expect(result.activities.skip(1).map((a) => a.carriedCost), [33, 34, 33]);
    expect(result.holding.cost, 0);
  });
}
