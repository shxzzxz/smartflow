import 'package:rational/rational.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/ledger_configuration_provider.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../provider/booking_quote_provider.dart';
import 'booking_rate_draft.dart';

part 'booking_rate_view_model.g.dart';

/// One draft per form and currency; quote refreshes preserve user confirmations.
@riverpod
class BookingRateViewModel extends _$BookingRateViewModel {
  BookingRateDraft? _draft;

  @override
  BookingRateState build({
    required Object scope,
    required Currency currency,
    BookingRates? historicalRates,
  }) {
    final base = ref.watch(ledgerBaseCurrencyProvider);
    if (historicalRates != null && historicalRates.baseCurrency != base) {
      throw StateError(
        'Historical booking base currency differs from the ledger',
      );
    }
    _draft ??= BookingRateDraft(
      confirmed: {
        if (historicalRates != null)
          currency: historicalRates.rateFor(currency),
      },
      historical: {if (historicalRates != null) currency},
    );
    final observations = currency == base
        ? null
        : ref.watch(bookingQuotesProvider).value?.quotes;
    return BookingRateState(
      currency: currency,
      baseCurrency: base,
      draft: _draft!.withQuotes(
        observations ?? {},
        DateTime.now(),
        baseCurrency: base,
      ),
    );
  }

  void confirm(Rational? rate) {
    _draft = state.draft.confirm(currency, rate);
    state = BookingRateState(
      currency: currency,
      baseCurrency: state.baseCurrency,
      draft: _draft!,
    );
  }
}

class BookingRateState {
  const BookingRateState({
    required this.currency,
    required this.baseCurrency,
    required this.draft,
  });

  final Currency currency;
  final Currency baseCurrency;
  final BookingRateDraft draft;

  BookingRates? get bookingRates =>
      draft.resolve([currency], baseCurrency: baseCurrency);
  String? get validationMessage => bookingRates == null
      ? '缺少 ${currency.code}→${baseCurrency.code} 汇率'
      : null;
}
