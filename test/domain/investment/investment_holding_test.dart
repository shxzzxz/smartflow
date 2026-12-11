import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/error/app_exception.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/domain/investment/entity/investment_activity.dart';
import 'package:smartflow/domain/investment/entity/investment_holding.dart';
import 'package:smartflow/domain/investment/entity/investment_platform.dart';
import 'package:smartflow/domain/investment/entity/investment_product.dart';
import 'package:smartflow/domain/investment/service/investment_posting_policy.dart';
import 'package:smartflow/domain/investment/valobj/investment_account.dart';
import 'package:smartflow/domain/investment/valobj/investment_enum.dart';
import 'package:smartflow/domain/investment/valobj/investment_oversell_exception.dart';
import 'package:smartflow/domain/investment/valobj/investment_posting.dart';

const key = (
  platformId: 'platform',
  productId: 'stock',
  venue: HoldingVenue.exchange,
);
const product = InvestmentProduct(
  id: 'stock',
  code: '600000',
  name: '测试股票',
  currency: Currency.cny,
  kind: InvestmentProductKind.stock,
);
Money money(int value) => Money(minorUnits: value, currency: Currency.cny);
InvestmentActivity activity(
  String id,
  InvestmentActivityKind kind,
  int quantity,
  int amount, {
  int day = 2,
  int fee = 0,
  String bookId = 'book',
}) => InvestmentActivity(
  id: id,
  key: key,
  bookId: bookId,
  kind: kind,
  occurredAt: DateTime.utc(2026, 1, day),
  quantity: quantity * 1000000,
  amount: money(amount),
  fee: money(fee),
  rates: BookingRates.baseOnly(Currency.cny),
);
InvestmentHolding holding() => InvestmentHolding(
  product: product,
  key: key,
  activities: [
    activity('opening', InvestmentActivityKind.opening, 0, 0, day: 1),
    activity('buy', InvestmentActivityKind.buy, 100, 100000),
    activity('sell', InvestmentActivityKind.sell, 40, 52000, day: 3),
  ],
);

void main() {
  test('historical revision owns later costs and accounting intent', () {
    final value = holding();
    value.revise(activity('buy', InvestmentActivityKind.buy, 100, 150000));
    expect((value.state.quantity, value.state.cost), (60000000, 90000));
    final sale = value.activities.last;
    expect(sale.carriedCost, 60000);
    final target = const InvestmentPostingPolicy().targets(
      sale,
      'account',
    )['profit']!;
    expect(target.kind, InvestmentPostingKind.loss);
    expect(target.amount.minorUnits, 8000);
    expect(
      value.changedActivities.map((a) => a.id),
      containsAll(['buy', 'sell']),
    );
  });

  test(
    'rejected historical oversell preserves aggregate state and history',
    () {
      final value = holding();
      expect(
        () => value.revise(
          activity('buy', InvestmentActivityKind.buy, 30, 100000),
        ),
        throwsA(isA<InvestmentOversellException>()),
      );
      expect((value.state.quantity, value.state.cost), (60000000, 60000));
      expect(value.activities[1].quantity, 100000000);
      expect(value.changedActivities, isEmpty);
    },
  );

  test(
    'idempotence, current-fact revisions and opening deletion are aggregate rules',
    () {
      final value = holding();
      value.record(activity('buy', InvestmentActivityKind.buy, 100, 100000));
      expect(value.changedActivities, isEmpty);
      value.revise(activity('buy', InvestmentActivityKind.buy, 100, 110000));
      value.revise(activity('buy', InvestmentActivityKind.buy, 100, 120000));
      expect(value.activities[1].amount.minorUnits, 120000);
      expect(value.state.cost, 72000);
      expect(
        () => value.record(
          activity('buy', InvestmentActivityKind.buy, 100, 100000),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(() => value.remove('opening'), throwsA(isA<BusinessException>()));
      expect(() => value.activities.clear(), throwsUnsupportedError);
    },
  );

  test(
    'deletion recomputes remaining history before marking activity removed',
    () {
      final value = holding();
      value.remove('sell');
      expect((value.state.quantity, value.state.cost), (100000000, 100000));
      expect(value.deletedActivityIds, {'sell'});
      expect(() => value.remove('opening'), throwsA(isA<BusinessException>()));
    },
  );

  test(
    'revision requires an existing activity with the same kind and book',
    () {
      final value = holding();
      expect(
        () => value.revise(
          activity('missing', InvestmentActivityKind.buy, 100, 110000),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(
        () => value.revise(
          activity('buy', InvestmentActivityKind.rights, 100, 110000),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(
        () => value.revise(
          activity(
            'buy',
            InvestmentActivityKind.buy,
            100,
            110000,
            bookId: 'other',
          ),
        ),
        throwsA(isA<BusinessException>()),
      );
      expect(value.changedActivities, isEmpty);
      expect(value.activities[1].amount.minorUnits, 100000);
    },
  );

  test(
    'platform owns account availability and holdings own their archive state',
    () {
      final platform = InvestmentPlatform(
        id: key.platformId,
        name: '券商',
        accounts: [
          InvestmentAccount(
            id: 'account',
            platformId: key.platformId,
            currency: Currency.cny,
            balance: money(-500),
            archived: false,
          ),
        ],
      );
      expect(platform.requireWritableAccount(product).id, 'account');
      expect(
        () => platform.setArchived(true).requireWritableAccount(product),
        throwsA(isA<BusinessException>()),
      );
      final value = holding();
      value.setArchived(true);
      expect((value.state.quantity, value.state.cost), (60000000, 60000));
      expect(
        () =>
            value.record(activity('later', InvestmentActivityKind.buy, 1, 100)),
        throwsA(isA<BusinessException>()),
      );
      expect(() => value.remove('sell'), throwsA(isA<BusinessException>()));
      value.setArchived(false);
      value.remove('sell');
      expect(value.state.quantity, 100000000);
    },
  );

  test('accounting policy separates principal, fee and zero profit', () {
    final targets = const InvestmentPostingPolicy().targets(
      activity(
        'sell',
        InvestmentActivityKind.sell,
        40,
        52000,
        fee: 200,
      ).withResult(carriedCost: 52000),
      'account',
    );
    expect(targets.keys, ['expense']);
    expect(targets['expense']!.amount.minorUnits, 200);
    expect(
      const InvestmentPostingPolicy().targets(
        activity('buy', InvestmentActivityKind.buy, 100, 100000),
        'account',
      ),
      isEmpty,
    );
  });
}
