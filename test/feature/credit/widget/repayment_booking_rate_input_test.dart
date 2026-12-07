import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/credit/widget/repayment_booking_rate_input.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';

import '../../../helper/ledger_configuration_override.dart';

void main() {
  testWidgets(
    'editing preserves historical rates offline and accepts a correction',
    (tester) async {
      final amount = TextEditingController(text: '10');
      addTearDown(amount.dispose);
      final form = GlobalKey<FormState>();
      BookingRates? saved;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            testLedgerConfigurationOverride(),
            bookingQuotesProvider.overrideWith(
              (ref) => Stream.value((checkedAt: null, quotes: const {})),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Form(
                key: form,
                child: RepaymentBookingRateInput(
                  currency: Currency.usd,
                  amountControllers: [amount],
                  initialRates: BookingRates(Currency.cny, {
                    Currency.usd: BookingRates.decodeRate('7'),
                  }),
                  onSaved: (rates) => saved = rates,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('70.00 CNY'), findsOneWidget);
      expect(form.currentState!.validate(), isTrue);
      form.currentState!.save();
      expect(saved!.rateFor(Currency.usd), BookingRates.decodeRate('7'));

      await tester.tap(find.byKey(const ValueKey('booking-base-amount')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '80');
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      form.currentState!.save();
      expect(saved!.rateFor(Currency.usd), BookingRates.decodeRate('8'));

      amount.text = '20';
      await tester.pump();
      expect(find.text('160.00 CNY'), findsOneWidget);
    },
  );
}
