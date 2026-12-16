import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/money/money.dart';
import 'package:smartflow/feature/shared/widget/finance/booking_rate_field.dart';
import '../../shared/view_model/booking_rate_view_model.dart';

/// Reusable form control for a cash amount and its confirmed booked value.
class RepaymentBookingRateInput extends ConsumerWidget {
  const RepaymentBookingRateInput({
    required this.provider,
    this.amountControllers = const [],
    this.fixedAmount,
    this.discountController,
    super.key,
  });

  final BookingRateViewModelProvider provider;
  final List<TextEditingController> amountControllers;
  final Money? fixedAmount;
  final TextEditingController? discountController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(provider);
    final currency = state.currency;
    final baseCurrency = state.baseCurrency;
    if (currency == baseCurrency) {
      return const SizedBox.shrink();
    }
    return FormField<void>(
      key: ValueKey(provider),
      validator: (_) => state.validationMessage,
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
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              BookingRateField(
                original: original,
                base: baseCurrency,
                quote: state.draft.quotes[currency],
                pinned: state.draft.confirmed[currency],
                historical: state.draft.historical.contains(currency),
                onChanged: ref.read(provider.notifier).confirm,
              ),
              if (field.errorText case final error?)
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          );
        },
      ),
    );
  }
}
