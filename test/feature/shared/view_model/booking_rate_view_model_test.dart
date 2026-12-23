import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/application/shared/financial_data/observation.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';
import 'package:smartflow/feature/shared/view_model/booking_rate_view_model.dart';

import '../../../helper/ledger_configuration_override.dart';

void main() {
  test(
    'missing foreign quote requires confirmation and isolates form drafts',
    () {
      final container = _container();
      addTearDown(container.dispose);
      final first = bookingRateViewModelProvider(
        scope: 'first',
        currency: Currency.usd,
      );
      final second = bookingRateViewModelProvider(
        scope: 'second',
        currency: Currency.usd,
      );
      container.listen(first, (_, _) {});
      container.listen(second, (_, _) {});
      expect(container.read(first).bookingRates, isNull);
      expect(container.read(first).validationMessage, contains('USD→CNY'));
      container.read(first.notifier).confirm(BookingRates.decodeRate('7'));
      expect(
        container.read(first).bookingRates!.rateFor(Currency.usd),
        BookingRates.decodeRate('7'),
      );
      expect(container.read(second).bookingRates, isNull);
      container.read(first.notifier).confirm(null);
      expect(container.read(first).bookingRates, isNull);
    },
  );

  test(
    'quote refresh preserves confirmations until the user selects the reference',
    () async {
      final observations = StreamController<ExchangeQuoteSnapshot>();
      final container = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          bookingQuotesProvider.overrideWith((ref) => observations.stream),
        ],
      );
      addTearDown(container.dispose);
      addTearDown(observations.close);
      final historicalRates = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('7'),
      });
      final provider = bookingRateViewModelProvider(
        scope: 'editing',
        currency: Currency.usd,
        historicalRates: historicalRates,
      );
      container.listen(provider, (_, _) {});
      observations.add(_snapshot('8'));
      await container.pump();
      expect(
        container.read(provider).bookingRates!.rateFor(Currency.usd),
        BookingRates.decodeRate('7'),
      );
      container.read(provider.notifier).confirm(BookingRates.decodeRate('9'));
      observations.add(_snapshot('10'));
      await container.pump();
      expect(
        container.read(provider).bookingRates!.rateFor(Currency.usd),
        BookingRates.decodeRate('9'),
      );
      container.read(provider.notifier).confirm(null);
      expect(
        container.read(provider).bookingRates!.rateFor(Currency.usd),
        BookingRates.decodeRate('10'),
      );
      expect(container.read(provider).draft.historical, isEmpty);
    },
  );

  test(
    'uses the configured base and rejects an inconsistent historical context',
    () {
      final container = _container(Currency.usd);
      addTearDown(container.dispose);
      final provider = bookingRateViewModelProvider(
        scope: 'usd-ledger',
        currency: Currency.usd,
      );
      container.listen(provider, (_, _) {});
      expect(container.read(provider).bookingRates!.baseCurrency, Currency.usd);
      final inconsistentRates = BookingRates.baseOnly(Currency.cny);
      final invalid = bookingRateViewModelProvider(
        scope: 'invalid',
        currency: Currency.usd,
        historicalRates: inconsistentRates,
      );
      expect(
        () => container.read(invalid),
        throwsA(
          predicate<Object>(
            (error) => error.toString().contains(
              'Historical booking base currency differs from the ledger',
            ),
          ),
        ),
      );
    },
  );
}

ProviderContainer _container([Currency base = Currency.cny]) =>
    ProviderContainer(
      overrides: [
        testLedgerConfigurationOverride(base),
        bookingQuotesProvider.overrideWith(
          (ref) => Stream.value((checkedAt: null, quotes: const {})),
        ),
      ],
    );

ExchangeQuoteSnapshot _snapshot(String rate) => (
  checkedAt: DateTime(2000),
  quotes: {
    Currency.usd: (
      currency: Currency.usd,
      date: DateTime(2000),
      cnyPerUnit: BookingRates.decodeRate(rate),
      source: DataProvider.safe,
    ),
  },
);
