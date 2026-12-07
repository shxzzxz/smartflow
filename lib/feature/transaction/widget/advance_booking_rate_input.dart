import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rational/rational.dart';

import '../../../application/shared/financial_data/cross_rate.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../widget/business/finance/booking_rate_field.dart';
import '../../shared/provider/booking_quote_provider.dart';

/// A zero-cash close displays the receivable being written off.
class AdvanceBookingRateInput extends ConsumerWidget {
  const AdvanceBookingRateInput({
    super.key,
    required this.outstanding,
    required this.controller,
    required this.onSaved,
    this.historicalRates,
    this.closing = false,
  });
  final Money outstanding;
  final TextEditingController controller;
  final ValueChanged<BookingRates> onSaved;
  final BookingRates? historicalRates;
  final bool closing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = outstanding.currency;
    final Currency baseCurrency =
        historicalRates?.baseCurrency ?? ref.watch(ledgerBaseCurrencyProvider);
    if (unit == baseCurrency) {
      return FormField<void>(
        onSaved: (_) =>
            onSaved(historicalRates ?? BookingRates.baseOnly(baseCurrency)),
        builder: (_) => const SizedBox.shrink(),
      );
    }
    final quote = referenceRate(
      original: unit,
      base: baseCurrency,
      asOf: DateTime.now(),
      quotes: ref.watch(bookingQuotesProvider).value?.quotes ?? {},
    );
    return FormField<Rational>(
      initialValue: historicalRates?.rates[unit],
      validator: (pinned) => pinned == null && quote == null
          ? '缺少 ${unit.code}→${baseCurrency.code} 汇率'
          : null,
      onSaved: (pinned) =>
          onSaved(BookingRates(baseCurrency, {unit: pinned ?? quote!.rate})),
      builder: (field) => ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, text, _) {
          final actual = Money.tryParse(text.text, currency: unit);
          final writeOff = closing && actual?.minorUnits == 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (writeOff) const Text('待核销金额折算'),
              BookingRateField(
                original: writeOff ? outstanding : actual ?? Money.zero(unit),
                base: baseCurrency,
                quote: quote,
                pinned: field.value,
                historical:
                    historicalRates != null && !field.hasInteractedByUser,
                onChanged: field.didChange,
              ),
            ],
          );
        },
      ),
    );
  }
}
