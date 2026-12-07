import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/ledger/query/drift_ledger_configuration_query.dart';

import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v71.dart' as v71;
import '../../helper/test_app_database.dart';

void main() {
  test('new datasets persist CNY independently of input defaults', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final query = DriftLedgerConfigurationQuery(db);
    expect((await query.read()).baseCurrency, Currency.cny);
    await db.customStatement(
      "UPDATE app_metadata SET value = 'USD' WHERE key = 'ledger.base_currency'",
    );
    expect((await query.read()).baseCurrency, Currency.usd);
    expect(defaultInputCurrency, Currency.cny);
  });

  test('missing or invalid units cannot relabel existing amounts', () async {
    final db = createTestDatabase();
    addTearDown(db.close);
    final query = DriftLedgerConfigurationQuery(db);
    await query.read();
    await db.customStatement(
      "UPDATE app_metadata SET value = 'UNKNOWN' WHERE key = 'ledger.base_currency'",
    );
    await expectLater(query.read(), throwsFormatException);
    await db.customStatement(
      "DELETE FROM app_metadata WHERE key = 'ledger.base_currency'",
    );
    await expectLater(query.read(), throwsStateError);
  });

  test('v71 to v72 records the historical base without reposting', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(71);
    final old = v71.DatabaseAtV71(schema.newConnection());
    await old.customStatement(
      "INSERT INTO accounts (id, name, account_type, account_subtype, account_profile_key, currency_code, balance_minor) "
      "VALUES ('cash', 'cash', 'asset', 'fund', 'ledger.fund', 'USD', 1234)",
    );
    await old.customStatement(
      'INSERT INTO transactions (id, business_purpose, occurred_at, posted_at, '
      'primary_amount_minor, base_amount_minor, currency_code, source_kind) '
      "VALUES ('tx', 'dailyExpense', 0, 0, 100, 700, 'USD', 'manual')",
    );
    await old.customStatement(
      "INSERT INTO app_metadata (key, value) VALUES ('settings.sample', 'kept')",
    );
    await old.close();
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 72);
    expect(
      (await DriftLedgerConfigurationQuery(db).read()).baseCurrency,
      Currency.cny,
    );
    final account = await (db.select(
      db.accounts,
    )..where((row) => row.id.equals('cash'))).getSingle();
    expect((account.currencyCode, account.balanceMinor), ('USD', 1234));
    final transaction = await db.select(db.transactions).getSingle();
    expect(
      (
        transaction.currencyCode,
        transaction.primaryAmountMinor,
        transaction.baseAmountMinor,
      ),
      ('USD', 100, 700),
    );
    final preference = await (db.select(
      db.appMetadata,
    )..where((row) => row.key.equals('settings.sample'))).getSingle();
    expect(preference.value, 'kept');
  });
}
