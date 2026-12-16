import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/booking_rates.dart';
import '../../../core/money/money.dart';
import 'package:smartflow/feature/shared/widget/finance/booking_rate_field.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

/// A zero-cash close displays the receivable being written off.
class AdvanceBookingRateInput extends ConsumerStatefulWidget {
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
  ConsumerState<AdvanceBookingRateInput> createState() =>
      _AdvanceBookingRateInputState();
}

class _AdvanceBookingRateInputState
    extends ConsumerState<AdvanceBookingRateInput> {
  final Object _scope = Object();

  @override
  Widget build(BuildContext context) {
    final unit = widget.outstanding.currency;
    final provider = bookingRateViewModelProvider(
      scope: _scope,
      currency: unit,
      historicalRates: widget.historicalRates,
    );
    final state = ref.watch(provider);
    final baseCurrency = state.baseCurrency;
    return FormField<void>(
      key: ValueKey(provider),
      validator: (_) => state.validationMessage,
      onSaved: (_) => widget.onSaved(state.bookingRates!),
      builder: (field) => unit == baseCurrency
          ? const SizedBox.shrink()
          : ValueListenableBuilder<TextEditingValue>(
              valueListenable: widget.controller,
              builder: (context, text, _) {
                final actual = Money.tryParse(text.text, currency: unit);
                final writeOff = widget.closing && actual?.minorUnits == 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (writeOff) const Text('待核销金额折算'),
                    BookingRateField(
                      original: writeOff
                          ? widget.outstanding
                          : actual ?? Money.zero(unit),
                      base: baseCurrency,
                      quote: state.draft.quotes[unit],
                      pinned: state.draft.confirmed[unit],
                      historical: state.draft.historical.contains(unit),
                      onChanged: ref.read(provider.notifier).confirm,
                    ),
                    if (field.errorText case final error?)
                      Text(
                        error,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}
