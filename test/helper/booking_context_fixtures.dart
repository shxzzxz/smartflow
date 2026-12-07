import 'package:smartflow/core/money/booking_rates.dart';
import 'package:smartflow/core/money/currency.dart';

/// Explicit CNY accounting context for fixtures predating multi-currency support.
BookingRates testBookingRates([Currency baseCurrency = Currency.cny]) =>
    BookingRates.baseOnly(baseCurrency);
