import 'package:drift/drift.dart' show Value;
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

Future<void> seedCurrencyAccount(
  AppDatabase database,
  String id, {
  Currency currency = Currency.cny,
}) => database
    .into(database.accounts)
    .insertOnConflictUpdate(
      AccountsCompanion.insert(
        id: id,
        name: id,
        accountType: AccountType.liability,
        currencyCode: Value(currency.code),
      ),
    );
