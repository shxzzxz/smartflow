import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/credit/widget/repayment_booking_rate_input.dart';
import 'package:smartflow/feature/shared/view_model/booking_rate_view_model.dart';
import 'package:smartflow/feature/shared/provider/booking_quote_provider.dart';

import '../../../helper/ledger_configuration_override.dart';

void main() {
  testWidgets(
    'editing preserves historical rates offline and accepts a correction',
    (tester) async {
      final amount = TextEditingController(text: '10');
      addTearDown(amount.dispose);
      final form = GlobalKey<FormState>();
      final historicalRates = BookingRates(Currency.cny, {
        Currency.usd: BookingRates.decodeRate('7'),
      });
      final provider = bookingRateViewModelProvider(
        scope: 'editing-test',
        currency: Currency.usd,
        historicalRates: historicalRates,
      );
      final container = ProviderContainer(
        overrides: [
          testLedgerConfigurationOverride(),
          bookingQuotesProvider.overrideWith(
            (ref) => Stream.value((checkedAt: null, quotes: const {})),
          ),
        ],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: Form(
                key: form,
                child: RepaymentBookingRateInput(
                  provider: provider,
                  amountControllers: [amount],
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
      expect(
        container.read(provider).bookingRates!.rateFor(Currency.usd),
        BookingRates.decodeRate('7'),
      );

      await tester.tap(find.byKey(const ValueKey('booking-base-amount')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(SfTextField), '80');
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      form.currentState!.save();
      expect(
        container.read(provider).bookingRates!.rateFor(Currency.usd),
        BookingRates.decodeRate('8'),
      );

      amount.text = '20';
      await tester.pump();
      expect(find.text('160.00 CNY'), findsOneWidget);
    },
  );
}
