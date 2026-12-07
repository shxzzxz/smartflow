import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rational/rational.dart';

import '../../../application/shared/financial_data/cross_rate.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../feature/shared/provider/booking_quote_provider.dart';
import '../../../widget/business/finance/booking_rate_field.dart';

/// Reusable form control for a cash amount and its confirmed booked value.
class RepaymentBookingRateInput extends ConsumerWidget {
  const RepaymentBookingRateInput({
    required this.currency,
    this.amountControllers = const [],
    this.fixedAmount,
    this.initialRates,
    this.discountController,
    required this.onSaved,
    super.key,
  });

  final BookingRates? initialRates;
  final Currency currency;
  final List<TextEditingController> amountControllers;
  final Money? fixedAmount;
  final TextEditingController? discountController;
  final ValueChanged<BookingRates> onSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final baseCurrency = ref.watch(ledgerBaseCurrencyProvider);
    if (currency == baseCurrency) {
      return FormField<void>(
        onSaved: (_) => onSaved(BookingRates.baseOnly(baseCurrency)),
        builder: (_) => const SizedBox.shrink(),
      );
    }
    final quote = referenceRate(
      original: currency,
      base: baseCurrency,
      asOf: DateTime.now(),
      quotes: ref.watch(bookingQuotesProvider).value?.quotes ?? {},
    );
    return FormField<Rational>(
      key: ValueKey(currency),
      initialValue: initialRates?.rateFor(currency),
      validator: (pinned) => pinned == null && quote == null
          ? '缺少 ${currency.code}→${baseCurrency.code} 汇率'
          : null,
      onSaved: (pinned) {
        final rate = pinned ?? quote?.rate;
        if (rate != null) {
          onSaved(BookingRates(baseCurrency, {currency: rate}));
        }
      },
      builder: (field) => ListenableBuilder(
        listenable: Listenable.merge([
          ...amountControllers,
          ?discountController,
        ]),
        builder: (context, _) {
          final gross =
              fixedAmount ??
              amountControllers.fold<Money>(
                Money.zero(currency),
                (total, controller) =>
                    total +
                    (Money.tryParse(controller.text, currency: currency) ??
                        Money.zero(currency)),
              );
          final discount = discountController == null
              ? Money.zero(currency)
              : Money.tryParse(discountController!.text, currency: currency) ??
                    Money.zero(currency);
          final amount = gross - discount;
          final original = amount.minorUnits < 0 ? amount.abs() : amount;
          return BookingRateField(
            original: original,
            base: baseCurrency,
            quote: quote,
            pinned: field.value,
            historical: initialRates != null,
            onChanged: field.didChange,
          );
        },
      ),
    );
  }
}
