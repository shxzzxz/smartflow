import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/application/investment/investment_command_api.dart';
import 'package:smartflow/application/investment/investment_query_api.dart';
import 'package:smartflow/application/investment/portfolio/query/port/investment_form_source.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/investment/view_model/investment_form_view_model.dart';

import '../../helper/book_selection_override.dart';
import '../../helper/ledger_configuration_override.dart';

void main() {
  test(
    'edit initialization maps fields and preserves later selections',
    () async {
      final date = DateTime.utc(2026, 12, 10, 6);
      const product = InvestmentProduct(
        id: 'product',
        code: '00001',
        name: '港股产品',
        currency: Currency.hkd,
        kind: InvestmentProductKind.fund,
      );
      final activity = InvestmentActivity(
        id: 'activity',
        key: (
          platformId: 'platform',
          productId: product.id,
          venue: HoldingVenue.offExchange,
        ),
        bookId: 'book',
        kind: InvestmentActivityKind.buy,
        occurredAt: date,
        quantity: 2500000,
        amount: const Money(minorUnits: 12500, currency: Currency.hkd),
        fee: const Money(minorUnits: 100, currency: Currency.hkd),
        rates: BookingRates(Currency.cny, {
          Currency.hkd: Rational.parse('0.9'),
        }),
        note: '原始备注',
        settlement: InvestmentSettlement(
          accountId: 'external',
          externalAmount: const Money(
            minorUnits: 12000,
            currency: Currency.cny,
          ),
          platformAmount: const Money(
            minorUnits: 12600,
            currency: Currency.hkd,
          ),
          rates: BookingRates(Currency.cny, {
            Currency.hkd: Rational.parse('0.95'),
          }),
        ),
      );
      final source = _Source(
        InvestmentFormData(
          snapshot: const InvestmentSnapshot(
            platforms: [
              InvestmentPlatformSummary(id: 'platform', name: '交易平台'),
            ],
            products: [product],
            holdings: [],
            accounts: [],
          ),
          activity: activity,
          accounts: const [],
        ),
      );
      final target = _target(
        InvestmentFormMode.activity,
        activityId: activity.id,
      );
      final container = _container(source, target);
      addTearDown(container.dispose);
      final subscription = container.listen(
        investmentFormViewModelProvider(target),
        (_, _) {},
      );
      addTearDown(subscription.close);
      final model = container.read(
        investmentFormViewModelProvider(target).notifier,
      );
      await Future.wait([model.initialize(), model.initialize()]);
      final state = container.read(investmentFormViewModelProvider(target));
      expect(source.reads, 1);
      expect(state.initialValues.name, product.name);
      expect(state.initialValues.code, product.code);
      expect(state.initialValues.quantity, '2.5');
      expect(state.initialValues.total, '125.00');
      expect(state.initialValues.fee, '1.00');
      expect(state.initialValues.note, '原始备注');
      expect(state.initialValues.externalPrincipal, '120.00');
      expect(state.initialValues.platformPrincipal, '126.00');
      expect(state.initialValues.rates[Currency.hkd], '19/20');
      expect(state.productKind, InvestmentProductKind.fund);
      expect(state.currency, Currency.hkd);
      expect(state.venue, HoldingVenue.offExchange);
      expect(state.platformId, 'platform');
      expect(state.settlementAccountId, 'external');
      expect(state.occurredAt!.isAtSameMomentAs(date), isTrue);

      model.selectSettlementAccount(null);
      final editedDate = DateTime(2026, 12, 11, 12);
      model.changeOccurredAt(editedDate);
      await model.initialize();
      final updated = container.read(investmentFormViewModelProvider(target));
      expect(source.reads, 1);
      expect(updated.settlementAccountId, isNull);
      expect(updated.occurredAt, editedDate);
    },
  );

  test(
    'existing product selection supplies currency and kind to the form',
    () async {
      const product = InvestmentProduct(
        id: 'stock',
        code: 'AAPL',
        name: '美元股票',
        currency: Currency.usd,
        kind: InvestmentProductKind.stock,
      );
      final source = _Source(
        const InvestmentFormData(
          snapshot: InvestmentSnapshot(
            platforms: [
              InvestmentPlatformSummary(id: 'platform', name: '原始平台'),
            ],
            products: [product],
            holdings: [],
            accounts: [],
          ),
          activity: null,
          accounts: [],
        ),
      );
      final target = _target(
        InvestmentFormMode.holding,
        platformId: 'platform',
      );
      final container = _container(source, target);
      addTearDown(container.dispose);
      final subscription = container.listen(
        investmentFormViewModelProvider(target),
        (_, _) {},
      );
      addTearDown(subscription.close);
      final model = container.read(
        investmentFormViewModelProvider(target).notifier,
      );
      await model.initialize();
      model.changeProductKind(InvestmentProductKind.fund);
      model.changeVenue(HoldingVenue.offExchange);
      model.selectProduct(product.id);
      final state = container.read(investmentFormViewModelProvider(target));
      expect(state.selectedProductId, product.id);
      expect(state.selectedProduct!.name, '美元股票');
      expect(state.currency, Currency.usd);
      expect(state.productKind, InvestmentProductKind.stock);
      expect(state.venue, HoldingVenue.exchange);
      model.selectPlatform('other');
      await model.initialize();
      expect(
        container.read(investmentFormViewModelProvider(target)).platformId,
        'other',
      );
    },
  );

  test('platform editing supplies the platform name as initial text', () async {
    final source = _Source(
      const InvestmentFormData(
        snapshot: InvestmentSnapshot(
          platforms: [InvestmentPlatformSummary(id: 'platform', name: '平台名称')],
          products: [],
          holdings: [],
          accounts: [],
        ),
        activity: null,
        accounts: [],
      ),
    );
    final target = _target(InvestmentFormMode.platform, platformId: 'platform');
    final container = _container(source, target);
    addTearDown(container.dispose);
    final subscription = container.listen(
      investmentFormViewModelProvider(target),
      (_, _) {},
    );
    addTearDown(subscription.close);
    await container
        .read(investmentFormViewModelProvider(target).notifier)
        .initialize();
    expect(
      container
          .read(investmentFormViewModelProvider(target))
          .initialValues
          .name,
      '平台名称',
    );
  });
}

InvestmentFormTarget _target(
  InvestmentFormMode mode, {
  String? platformId,
  String? activityId,
}) => (
  mode: mode,
  platformId: platformId,
  productId: null,
  venue: HoldingVenue.exchange,
  activityId: activityId,
  kind: null,
);

ProviderContainer _container(_Source source, InvestmentFormTarget target) =>
    ProviderContainer(
      overrides: [
        testLedgerConfigurationOverride(),
        bookSelectionTestOverride,
        bookListTestOverride,
        investmentFormQueryServiceProvider.overrideWithValue(
          InvestmentFormQueryService(source),
        ),
        investmentFormViewModelProvider(
          target,
        ).overrideWith(() => _OfflineForm(target)),
      ],
    );

class _OfflineForm extends InvestmentFormViewModel {
  _OfflineForm(super.target);

  @override
  Future<void> suggestRates(Set<Currency> currencies) async {}
}

class _Source implements InvestmentFormSource {
  _Source(this.data);
  final InvestmentFormData data;
  int reads = 0;

  @override
  Future<InvestmentFormData> formData({
    String? activityId,
    String? platformId,
    String? productId,
    HoldingVenue? venue,
  }) async {
    reads++;
    return data;
  }
}
