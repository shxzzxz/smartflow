import 'package:rational/rational.dart';
import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../database/app_database.dart';

Future<Map<String, BookingRates>> loadBookingRates(
  AppDatabase db,
  Set<String> ids, {
  required Currency baseCurrency,
}) async {
  if (ids.isEmpty) return {};
  final rows = await (db.select(
    db.transactionBookingRates,
  )..where((r) => r.transactionId.isIn(ids))).get();
  final grouped = <String, Map<Currency, Rational>>{};
  for (final row in rows) {
    (grouped[row.transactionId] ??= {})[Currency.parse(row.currencyCode)] =
        BookingRates.decodeRate(row.rate);
  }
  return {
    for (final e in grouped.entries) e.key: BookingRates(baseCurrency, e.value),
  };
}
