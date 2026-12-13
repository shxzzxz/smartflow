import 'package:drift/drift.dart';
import '../../../../domain/investment/valobj/investment_enum.dart';

@DataClassName('InvestmentPlatformRow')
class InvestmentPlatforms extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InvestmentPlatformAccountRow')
class InvestmentPlatformAccounts extends Table {
  TextColumn get platformId => text()();
  TextColumn get currencyCode => text()();
  TextColumn get accountId => text().unique()();
  @override
  Set<Column> get primaryKey => {platformId, currencyCode};
}

@DataClassName('InvestmentProductRow')
class InvestmentProducts extends Table {
  TextColumn get id => text()();
  TextColumn get code => text()();
  TextColumn get name => text()();
  TextColumn get currencyCode => text()();
  TextColumn get kind => textEnum<InvestmentProductKind>()();
  TextColumn get exchange => text().nullable()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InvestmentHoldingRow')
class InvestmentHoldings extends Table {
  TextColumn get id => text()();
  TextColumn get platformId => text()();
  TextColumn get productId => text()();
  TextColumn get venue => textEnum<HoldingVenue>()();
  IntColumn get quantity => integer()();
  IntColumn get cost => integer()();
  TextColumn get currencyCode => text()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  @override
  Set<Column> get primaryKey => {id};
  @override
  List<Set<Column>> get uniqueKeys => [
    {platformId, productId, venue},
  ];
}

@TableIndex(
  name: 'investment_activities_holding_order',
  columns: {#holdingId, #occurredAt, #id},
)
@DataClassName('InvestmentActivityRow')
class InvestmentActivities extends Table {
  TextColumn get id => text()();
  TextColumn get holdingId => text()();
  TextColumn get bookId => text()();
  TextColumn get kind => textEnum<InvestmentActivityKind>()();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get quantity => integer()();
  IntColumn get amountMinor => integer()();
  IntColumn get feeMinor => integer()();
  TextColumn get currencyCode => text()();
  TextColumn get ratesJson => text()();
  TextColumn get settlementJson => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get version => integer()();
  IntColumn get carriedCost => integer()();
  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('InvestmentProjectionRow')
class InvestmentProjections extends Table {
  TextColumn get activityId => text()();
  TextColumn get role => text()();
  TextColumn get transactionId => text().unique()();
  TextColumn get signature => text()();
  @override
  Set<Column> get primaryKey => {activityId, role};
}
