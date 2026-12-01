import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/application/data_management/backup/backup_migration.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v71.dart' as v71;
import '../../generated_migrations/schema_v72.dart' as v72;
import '../../generated_migrations/schema_v73.dart' as v73;

void main() {
  test('v73 数据库和 v23 备份将红利税转为持仓税费，保留用途和账面结果', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(73);
    final old = v73.DatabaseAtV73(schema.newConnection());
    await old.customStatement(
      "INSERT INTO investment_activities(id,account_id,product_id,venue,book_id,kind,occurred_at,quantity_micros,amount_minor,fee_minor,quantity_after_micros,cost_after_minor) VALUES ('tax','a','p','mainland','b','dividendTax',100,0,0,250,9000000,3500)",
    );
    final legacy = (await old.customSelect('''
      SELECT id, account_id AS accountId, product_id AS productId, venue, book_id AS bookId,
             kind, occurred_at * 1000 AS occurredAt, quantity_micros AS quantityMicros,
             amount_minor AS amountMinor, fee_minor AS feeMinor, quantity_after_micros AS quantityAfterMicros,
             cost_after_minor AS costAfterMinor, sale_basis_minor AS saleBasisMinor FROM investment_activities
    ''').getSingle()).data;
    await old.close();
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 74);
    final expected = {...legacy, 'kind': 'holdingFee', 'note': '补扣红利税'};
    expect(
      (await db.select(db.investmentActivities).getSingle()).toJson(),
      expected,
    );
    expect(await db.select(db.transactions).get(), isEmpty);
    final upgraded = BackupMigration.upgrade(
      BackupSnapshot(
        tables: {
          'investment_activities': [legacy],
        },
      ),
      fromVersion: 23,
    );
    expect(upgraded.rows('investment_activities').single, expected);
  });
  test('v72 与 v22 备份按同一顺序回填成本，分摊到分且不重复过账', () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(72);
    final old = v72.DatabaseAtV72(schema.newConnection());
    final rows = [
      for (final (id, account, kind, n, amount) in [
        ('c', 'i', 'sell', 1, 50),
        ('a', 'i', 'opening', 2, 101),
        ('b', 'j', 'opening', 1, 75),
        ('d', 'i', 'sell', 1, 50),
      ])
        {
          'id': id,
          'accountId': account,
          'productId': 'p',
          'venue': 'mainland',
          'bookId': 'b',
          'kind': kind,
          'occurredAt': 100,
          'quantityMicros': n * 1000000,
          'amountMinor': amount,
          'feeMinor': 0,
        },
    ];
    for (final r in rows) {
      await old.customStatement(
        'INSERT INTO investment_activities(id,account_id,product_id,venue,book_id,kind,occurred_at,quantity_micros,amount_minor,fee_minor) VALUES(?,?,?,?,?,?,?,?,?,?)',
        r.values.toList(),
      );
    }
    await old.close();
    final db = AppDatabase(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, 73);
    final actual = {
      for (final r
          in await db
              .customSelect(
                'SELECT id, quantity_after_micros, cost_after_minor, sale_basis_minor FROM investment_activities',
              )
              .get())
        r.read<String>('id'): (
          r.read<int>('quantity_after_micros'),
          r.read<int>('cost_after_minor'),
          r.read<int>('sale_basis_minor'),
        ),
    };
    expect(actual, {
      'a': (2000000, 101, 0),
      'b': (1000000, 75, 0),
      'c': (1000000, 50, 51),
      'd': (0, 0, 50),
    });
    expect(await db.select(db.transactions).get(), isEmpty);
    final backup = BackupMigration.upgrade(
      BackupSnapshot(tables: {'investment_activities': rows}),
      fromVersion: 22,
    );
    expect({
      for (final r in backup.rows('investment_activities'))
        r['id']: (
          r['quantityAfterMicros'],
          r['costAfterMinor'],
          r['saleBasisMinor'],
        ),
    }, actual);
  });
  test(
    'v71 migrates only the investment profile, including archived accounts',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(71);
      final old = v71.DatabaseAtV71(schema.newConnection());
      await old.customStatement(
        "INSERT INTO accounts (id,name,account_type,account_subtype,account_profile_key,balance_minor,archived_at) VALUES ('i','投资','asset','fund','investment.account',123,99),('f','资金','asset','fund','ledger.fund',456,NULL)",
      );
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 72);
      final rows = await db
          .customSelect(
            "SELECT account_subtype,balance_minor,archived_at FROM accounts WHERE id IN ('i','f') ORDER BY id",
          )
          .get();
      expect(rows.map((r) => r.data), [
        {'account_subtype': 'fund', 'balance_minor': 456, 'archived_at': null},
        {
          'account_subtype': 'investment',
          'balance_minor': 123,
          'archived_at': 99,
        },
      ]);
    },
  );

  test(
    'v21 backup migrates investment without changing other account or holding data',
    () {
      const fund = {
        'id': 'f',
        'accountType': 'asset',
        'accountSubtype': 'fund',
        'accountProfileKey': 'ledger.fund',
      };
      final investment = {
        ...fund,
        'id': 'i',
        'accountProfileKey': 'investment.account',
        'balanceMinor': 1234,
      };
      final snapshot = BackupSnapshot(
        tables: {
          'accounts': [fund, investment],
          'investment_activities': [
            {
              'id': 'activity',
              'accountId': 'i',
              'productId': 'p',
              'venue': 'mainland',
              'kind': 'opening',
              'occurredAt': 100,
              'amountMinor': 25,
              'quantityMicros': 1000000,
            },
          ],
        },
      );
      final next = BackupMigration.upgrade(snapshot, fromVersion: 21);
      expect(next.rows('accounts'), [
        fund,
        {...investment, 'accountSubtype': 'investment'},
      ]);
      expect(next.rows('investment_activities'), [
        {
          ...snapshot.rows('investment_activities').single,
          'quantityAfterMicros': 1000000,
          'costAfterMinor': 25,
          'saleBasisMinor': 0,
          'note': null,
        },
      ]);
    },
  );
}
