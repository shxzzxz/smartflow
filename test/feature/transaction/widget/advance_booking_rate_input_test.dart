import 'dart:async';

import '../../../helper/ledger_configuration_override.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/application/shared/financial_data/observation.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';
import 'package:smartflow/feature/transaction/widget/advance_booking_rate_input.dart';

void main() {
  testWidgets('zero cash closes offline at the confirmed outstanding amount', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    final controller = TextEditingController(text: '0');
    addTearDown(controller.dispose);
    BookingRates? saved;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookingQuotesProvider.overrideWith(
            (ref) => Stream.value((checkedAt: null, quotes: {})),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: AdvanceBookingRateInput(
                outstanding: Money.parse('100', currency: Currency.usd),
                controller: controller,
                closing: true,
                onSaved: (value) => saved = value,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isFalse);
    expect(find.text('待核销金额折算'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('booking-base-amount')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SfTextField), '720');
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved!.rateFor(Currency.usd), BookingRates.decodeRate('36/5'));
    expect(controller.text, '0');
  });

  testWidgets('historical and confirmed rates survive quote refreshes', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    final controller = TextEditingController(text: '100');
    addTearDown(controller.dispose);
    final observations = StreamController<ExchangeQuoteSnapshot>();
    addTearDown(observations.close);
    BookingRates? saved;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          bookingQuotesProvider.overrideWith((ref) => observations.stream),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: AdvanceBookingRateInput(
                outstanding: Money.parse('100', currency: Currency.usd),
                controller: controller,
                historicalRates: BookingRates(Currency.cny, {
                  Currency.usd: BookingRates.decodeRate('7'),
                }),
                onSaved: (value) => saved = value,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    observations.add(_snapshot('8'));
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved!.rateFor(Currency.usd), BookingRates.decodeRate('7'));

    await tester.tap(find.byKey(const ValueKey('booking-base-amount')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(SfTextField), '900');
    await tester.tap(find.text('确认'));
    await tester.pumpAndSettle();
    observations.add(_snapshot('10'));
    await tester.pumpAndSettle();
    expect(form.currentState!.validate(), isTrue);
    form.currentState!.save();
    expect(saved!.rateFor(Currency.usd), BookingRates.decodeRate('9'));
  });
}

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
