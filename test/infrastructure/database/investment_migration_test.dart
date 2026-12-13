import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v71.dart' as v71;
import '../../generated_migrations/schema_v72.dart' as v72;
import '../../generated_migrations/schema_v73.dart' as v73;

void main() {
  test('v73 runtime uniqueness is removed without losing holdings', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(73);
    final old = v73.DatabaseAtV73(schema.newConnection());
    // The v73 snapshot omitted a constraint present in fresh runtime databases.
    await old.customStatement('DROP TABLE investment_products');
    await old.customStatement('''
CREATE TABLE investment_products (
  id TEXT NOT NULL,
  code TEXT NOT NULL,
  name TEXT NOT NULL,
  currency_code TEXT NOT NULL,
  kind TEXT NOT NULL,
  PRIMARY KEY (id),
  UNIQUE (code, currency_code, kind)
)
''');
    await old.customStatement(
      "INSERT INTO investment_products VALUES "
      "('p', '000001', 'Original name', 'CNY', 'stock')",
    );
    await old.customStatement(
      "INSERT INTO investment_holdings "
      "(id, platform_id, product_id, venue, quantity, cost, currency_code, archived) "
      "VALUES ('h', 'platform', 'p', 'exchange', 12000000, 3400, 'CNY', 1)",
    );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 74);
    final product = await db.select(db.investmentProducts).getSingle();
    expect(
      (product.id, product.code, product.name, product.currencyCode),
      ('p', '000001', 'Original name', 'CNY'),
    );
    expect(product.exchange, isNull);
    final holding = await db.select(db.investmentHoldings).getSingle();
    expect(
      (
        holding.id,
        holding.productId,
        holding.quantity,
        holding.cost,
        holding.archived,
      ),
      ('h', 'p', 12000000, 3400, true),
    );
    await db.customStatement(
      "INSERT INTO investment_products VALUES "
      "('sse', '000001', 'SSE product', 'CNY', 'stock', 'SSE'), "
      "('szse', '000001', 'SZSE product', 'CNY', 'stock', 'SZSE')",
    );
    expect(await db.select(db.investmentProducts).get(), hasLength(3));
    expect(
      await db
          .customSelect('PRAGMA foreign_key_list(investment_products)')
          .get(),
      isEmpty,
    );
  });

  test(
    'v73 to v74 preserves product facts and leaves exchange unknown',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(73);
      final old = v73.DatabaseAtV73(schema.newConnection());
      await old.customStatement(
        "INSERT INTO investment_products (id, code, name, currency_code, kind) VALUES ('p', '000001', '平安银行', 'CNY', 'stock')",
      );
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 74);
      final product = await db.select(db.investmentProducts).getSingle();
      expect(product.code, '000001');
      expect(product.name, '平安银行');
      expect(product.exchange, isNull);
      expect(
        (await db
            .customSelect('PRAGMA foreign_key_list(investment_products)')
            .get()),
        isEmpty,
      );
    },
  );
  test(
    'v71 to v72 creates empty investment tables without changing ledger facts',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(71);
      final old = v71.DatabaseAtV71(schema.newConnection());
      await old.customStatement(
        "INSERT INTO app_metadata (key, value) VALUES ('ledger.base_currency', 'CNY')",
      );
      await old.customStatement(
        "INSERT INTO accounts (id, name, account_type, account_subtype, account_profile_key, balance_minor, currency_code) VALUES ('old', '旧美元账户', 'asset', 'fund', 'ledger.fund', -12345, 'USD')",
      );
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 72);
      final account = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('old'))).getSingle();
      expect((account.balanceMinor, account.currencyCode), (-12345, 'USD'));
      expect(await db.select(db.investmentActivities).get(), isEmpty);
      expect(await db.select(db.investmentHoldings).get(), isEmpty);
      final keys = await db
          .customSelect('PRAGMA foreign_key_list(investment_activities)')
          .get();
      expect(keys, isEmpty);
    },
  );

  test(
    'v72 to v73 preserves investment facts and migrates holding identity',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(72);
      final old = v72.DatabaseAtV72(schema.newConnection());
      await old.customStatement(
        "INSERT INTO investment_platforms (id, name, archived) "
        "VALUES ('platform-1', '测试平台', 0)",
      );
      await old.customStatement(
        "INSERT INTO investment_products "
        "(id, market, code, name, currency_code, kind) "
        "VALUES ('product-1', 'sh', '600000', '浦发银行', 'CNY', 'stock')",
      );
      await old.customStatement(
        "INSERT INTO investment_platform_products "
        "(platform_id, product_id, archived) "
        "VALUES ('platform-1', 'product-1', 1)",
      );
      await old.customStatement(
        "INSERT INTO investment_holdings "
        "(platform_id, product_id, venue, quantity, cost) "
        "VALUES ('platform-1', 'product-1', 'exchange', 123000000, 456789)",
      );
      await old.customStatement(
        "INSERT INTO investment_activities "
        "(id, platform_id, product_id, venue, book_id, kind, occurred_at, "
        "quantity, amount_minor, fee_minor, currency_code, rates_json, "
        "settlement_json, note, version, carried_cost) "
        "VALUES ('activity-1', 'platform-1', 'product-1', 'exchange', "
        "'book-1', 'opening', 1700000000000, 123000000, 456789, 0, 'CNY', "
        "'{\"CNY\":\"1\"}', NULL, NULL, 4, 456789)",
      );
      await old.customStatement(
        "INSERT INTO investment_projections "
        "(activity_id, role, transaction_id, signature) "
        "VALUES ('activity-1', 'openingAdjustment', 'transaction-1', 'sig-1')",
      );
      await old.close();

      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 73);

      final product =
          (await db
                  .customSelect('SELECT * FROM investment_products')
                  .getSingle())
              .data;
      expect(product, {
        'id': 'product-1',
        'code': '600000',
        'name': '浦发银行',
        'currency_code': 'CNY',
        'kind': 'stock',
      });
      expect(
        (await db.customSelect('PRAGMA table_info(investment_products)').get())
            .map((row) => row.read<String>('name')),
        isNot(contains('market')),
      );

      final holding =
          (await db
                  .customSelect('SELECT * FROM investment_holdings')
                  .getSingle())
              .data;
      expect(holding, {
        'id': '10:platform-19:product-1:exchange',
        'platform_id': 'platform-1',
        'product_id': 'product-1',
        'venue': 'exchange',
        'quantity': 123000000,
        'cost': 456789,
        'currency_code': 'CNY',
        'archived': 1,
      });

      final activity =
          (await db
                  .customSelect('SELECT * FROM investment_activities')
                  .getSingle())
              .data;
      expect(activity, {
        'id': 'activity-1',
        'holding_id': '10:platform-19:product-1:exchange',
        'book_id': 'book-1',
        'kind': 'opening',
        'occurred_at': 1700000000000,
        'quantity': 123000000,
        'amount_minor': 456789,
        'fee_minor': 0,
        'currency_code': 'CNY',
        'rates_json': '{"CNY":"1"}',
        'settlement_json': null,
        'note': null,
        'version': 4,
        'carried_cost': 456789,
      });
      expect(
        (await db.customSelect('SELECT * FROM investment_projections').get())
            .single
            .data,
        {
          'activity_id': 'activity-1',
          'role': 'openingAdjustment',
          'transaction_id': 'transaction-1',
          'signature': 'sig-1',
        },
      );
      expect(
        await db
            .customSelect(
              "SELECT name FROM sqlite_master "
              "WHERE type = 'table' AND name = 'investment_platform_products'",
            )
            .get(),
        isEmpty,
      );
      for (final table in [
        'investment_products',
        'investment_holdings',
        'investment_activities',
      ]) {
        expect(
          await db.customSelect('PRAGMA foreign_key_list($table)').get(),
          isEmpty,
        );
      }
    },
  );
}
