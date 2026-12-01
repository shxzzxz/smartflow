import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/data_management/backup/backup_migration.dart';
import 'package:smartflow/application/data_management/backup/backup_models.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';

import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v70.dart' as v70;

void main() {
  test(
    'v70 creates the investment tables and migrates only investment accounts',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(70);
      final old = v70.DatabaseAtV70(schema.newConnection());
      await old.customStatement('''
      INSERT INTO accounts (id,name,account_type,account_subtype,account_profile_key,balance_minor,archived_at)
      VALUES ('i','投资','asset','fund','investment.account',123,99),
             ('f','资金','asset','fund','ledger.fund',456,NULL)
    ''');
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 71);
      final rows = await db.customSelect('''
      SELECT id,account_subtype,balance_minor,archived_at FROM accounts
      WHERE id IN ('i','f') ORDER BY id
    ''').get();
      expect(rows.map((r) => r.data), [
        {
          'id': 'f',
          'account_subtype': 'fund',
          'balance_minor': 456,
          'archived_at': null,
        },
        {
          'id': 'i',
          'account_subtype': 'investment',
          'balance_minor': 123,
          'archived_at': 99,
        },
      ]);
      expect(await db.select(db.investmentProducts).get(), isEmpty);
      expect(await db.select(db.investmentActivities).get(), isEmpty);
    },
  );

  test(
    'v20 backup keeps balances and category IDs and adds empty investment tables',
    () {
      const fund = {
        'id': 'f',
        'accountType': 'asset',
        'accountSubtype': 'fund',
        'accountProfileKey': 'ledger.fund',
        'balanceMinor': 456,
      };
      final investment = {
        ...fund,
        'id': 'i',
        'accountProfileKey': 'investment.account',
        'balanceMinor': 123,
        'archivedAt': 99,
      };
      const income = {
        'id': 'old-income',
        'name': '投资收益',
        'accountType': 'income',
        'source': 'builtin',
      };
      const entry = {'id': 'e', 'accountId': 'old-income'};
      final snapshot = BackupSnapshot(
        tables: {
          'accounts': [fund, investment, income],
          'entries': [entry],
        },
      );
      final next = BackupMigration.upgrade(snapshot, fromVersion: 20);
      final accounts = {
        for (final row in next.rows('accounts')) row['id']: row,
      };
      expect(accounts['f'], fund);
      expect(accounts['i'], {...investment, 'accountSubtype': 'investment'});
      expect(accounts['old-income'], {
        ...income,
        'systemKey': 'investmentIncome',
      });
      expect(
        accounts.values.singleWhere(
          (r) => r['systemKey'] == 'capitalGain',
        )['parentId'],
        'old-income',
      );
      expect(next.rows('entries'), [entry]);
      for (final name in ['investment_products', 'investment_activities']) {
        expect(next.tables[name], isEmpty);
        expect(BackupMigration.requiredTablesFor(20), isNot(contains(name)));
        expect(BackupMigration.requiredTablesFor(21), contains(name));
      }
    },
  );
}
