import 'package:drift/drift.dart';

import '../../../../domain/ledger/valobj/ledger_enum.dart';
import '../../../../domain/ledger/entity/book.dart';

@DataClassName('TransactionRow')
class Transactions extends Table {
  TextColumn get currencyCode => text().withDefault(const Constant('CNY'))();
  IntColumn get baseAmountMinor => integer()();
  @override
  String get tableName => 'transactions';

  TextColumn get id => text()();
  TextColumn get bookId =>
      text().named('book_id').withDefault(const Constant(Book.dailyId))();
  TextColumn get businessPurpose =>
      textEnum<BusinessPurpose>().named('business_purpose')();
  DateTimeColumn get occurredAt => dateTime().named('occurred_at')();
  DateTimeColumn get postedAt => dateTime().named('posted_at')();
  IntColumn get primaryAmountMinor => integer().named('primary_amount_minor')();
  TextColumn get counterpartyId => text().named('counterparty_id').nullable()();
  TextColumn get note => text().nullable()();
  TextColumn get parentTransactionId =>
      text().named('parent_transaction_id').nullable()();
  BoolColumn get isExcludedFromStats => boolean()
      .named('is_excluded_from_stats')
      .withDefault(const Constant(false))();
  BoolColumn get isExcludedFromBudget => boolean()
      .named('is_excluded_from_budget')
      .withDefault(const Constant(false))();
  TextColumn get sourceKind => textEnum<SourceKind>().named('source_kind')();
  TextColumn get ownerType => text().named('owner_type').nullable()();
  TextColumn get ownerId => text().named('owner_id').nullable()();
  DateTimeColumn get createdAt =>
      dateTime().named('created_at').withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt =>
      dateTime().named('updated_at').withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}
