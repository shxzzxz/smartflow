import 'package:drift/drift.dart';

@DataClassName('InvestmentProductRow')
class InvestmentProducts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get code => text()();
  TextColumn get market => text()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InvestmentActivityRow')
@TableIndex(
  name: 'investment_holding_order_idx',
  columns: {#accountId, #productId, #venue, #occurredAt, #id},
)
class InvestmentActivities extends Table {
  TextColumn get id => text()();
  TextColumn get accountId => text()();
  TextColumn get productId => text()();
  TextColumn get bookId => text()();
  TextColumn get kind => text()();
  TextColumn get venue => text()();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get quantityMicros => integer()();
  IntColumn get amountMinor => integer()();
  IntColumn get feeMinor => integer()();
  TextColumn get note => text().nullable()();
  IntColumn get quantityAfterMicros =>
      integer().withDefault(const Constant(0))();
  IntColumn get costAfterMinor => integer().withDefault(const Constant(0))();
  IntColumn get saleBasisMinor => integer().withDefault(const Constant(0))();
  @override
  Set<Column> get primaryKey => {id};
}
