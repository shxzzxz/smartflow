import 'package:smartflow/infrastructure/database/app_database.dart';

/// Complete the CNY transaction fixtures inserted directly through SQL.
Future<void> seedBookingRates(AppDatabase db) => db.customStatement(
  'INSERT OR IGNORE INTO transaction_booking_rates '
  '(transaction_id, currency_code, rate) '
  "SELECT id, 'CNY', '1' FROM transactions",
);
