import 'package:drift/drift.dart';

@DataClassName('TransactionBookingRateRow')
class TransactionBookingRates extends Table {
  TextColumn get transactionId => text()();
  TextColumn get currencyCode => text()();
  TextColumn get rate => text()();

  @override
  Set<Column> get primaryKey => {transactionId, currencyCode};
}
