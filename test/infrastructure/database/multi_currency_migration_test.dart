import 'dart:io';

import 'package:drift/drift.dart' show Migrator;
import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
import 'package:smartflow/infrastructure/ledger/query/drift_ledger_configuration_query.dart';
import '../../generated_migrations/schema.dart';
import '../../generated_migrations/schema_v70.dart' as v70;

void main() {
  test(
    'v70 amounts, balances and booking rates are backfilled without reposting',
    () async {
      final verifier = SchemaVerifier(GeneratedHelper());
      final schema = await verifier.schemaAt(70);
      final old = v70.DatabaseAtV70(schema.newConnection());
      await old.customStatement(
        "INSERT INTO accounts(id, name, account_type, account_subtype, account_profile_key, balance_minor) VALUES('cash','cash','asset','fund','ledger.fund',1234)",
      );
      await old.customStatement(
        "INSERT INTO transactions(id, business_purpose, occurred_at, posted_at, primary_amount_minor, source_kind) VALUES('tx','dailyExpense',0,0,123,'manual')",
      );
      await old.customStatement(
        "INSERT INTO transaction_lines(id,transaction_id,line_no,role,amount_minor) VALUES('l','tx',1,'expenseCategory',123)",
      );
      await old.customStatement(
        "INSERT INTO entries(id, transaction_id, account_id, direction, amount_minor) VALUES('e','tx','cash','credit',123)",
      );
      await old.customStatement(
        'INSERT INTO amortization_plans '
        '(id, kind, deferral_account_id, total_amount_minor, cadence_unit, '
        'cadence_interval, first_recognition_at, recognition_count, '
        'initial_transaction_id) '
        "VALUES ('plan', 'prepaidExpense', 'cash', 123, 'monthly', 1, 0, 1, 'tx')",
      );
      await old.customStatement(
        "INSERT INTO app_metadata (key, value) VALUES ('settings.sample', 'kept')",
      );
      final originalRows = <String, List<Map<String, Object?>>>{};
      for (final table in [
        'accounts',
        'transactions',
        'transaction_lines',
        'entries',
        'amortization_plans',
      ]) {
        originalRows[table] =
            (await old.customSelect('SELECT * FROM $table').get())
                .map((row) => row.data)
                .toList();
      }
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 71);
      expect(
        (await DriftLedgerConfigurationQuery(db).read()).baseCurrency,
        Currency.cny,
      );
      expect(
        (await db
                .customSelect(
                  "SELECT value FROM app_metadata WHERE key = 'settings.sample'",
                )
                .getSingle())
            .read<String>('value'),
        'kept',
      );
      for (final table in originalRows.keys) {
        final rows = await db.customSelect('SELECT * FROM $table').get();
        // Opening the current schema also seeds built-ins. Compare the
        // pre-existing rows independently of that startup initialization.
        expect([
          for (final row in rows.where(
            (row) => row.data['id'] == originalRows[table]!.single['id'],
          ))
            Map<String, Object?>.from(row.data)
              ..remove('currency_code')
              ..remove('base_amount_minor'),
        ], originalRows[table]);
      }
      expect(
        (await db.select(db.amortizationPlans).getSingle()).currencyCode,
        'CNY',
      );
      final account = await (db.select(
        db.accounts,
      )..where((r) => r.id.equals('cash'))).getSingle();
      expect((account.balanceMinor, account.currencyCode), (1234, 'CNY'));
      for (final table in ['transactions', 'entries', 'transaction_lines']) {
        final row = await db
            .customSelect('SELECT currency_code, base_amount_minor FROM $table')
            .getSingle();
        expect(
          (row.data['currency_code'], row.data['base_amount_minor']),
          ('CNY', 123),
        );
      }
      final rate = await db.select(db.transactionBookingRates).getSingle();
      expect(
        (rate.transactionId, rate.currencyCode, rate.rate),
        ('tx', 'CNY', '1'),
      );
      expect(
        await db
            .customSelect('PRAGMA foreign_key_list(transaction_booking_rates)')
            .get(),
        isEmpty,
      );
    },
  );

  test('failed multicurrency upgrade rolls back all facts and units', () async {
    final directory = await Directory.systemTemp.createTemp(
      'smartflow_currency_migration_rollback_',
    );
    addTearDown(() => directory.delete(recursive: true));
    final file = File('${directory.path}/schema.sqlite');
    final old = v70.DatabaseAtV70(NativeDatabase(file));
    final migrator = Migrator(old);
    for (final table in old.allTables) {
      await migrator.createTable(table);
    }
    await old.customStatement(
      "INSERT INTO accounts (id, name, account_type, balance_minor) "
      "VALUES ('cash', 'Cash', 'asset', -1234)",
    );
    await old.customStatement(
      'INSERT INTO transactions (id, business_purpose, occurred_at, posted_at, '
      'primary_amount_minor, source_kind) '
      "VALUES ('tx', 'dailyExpense', 0, 0, 123, 'manual')",
    );
    await old.customStatement(
      'INSERT INTO commercial_insurances '
      '(id, name, insurer_name, category, coverage_start_date, '
      'coverage_amount_minor) '
      "VALUES ('policy', 'Policy', 'Insurer', 'medical', 0, 0)",
    );
    await old.customStatement(
      'CREATE TRIGGER fail_currency_upgrade BEFORE INSERT ON app_metadata '
      "WHEN NEW.key = 'ledger.base_currency' "
      "BEGIN SELECT RAISE(ABORT, 'injected migration failure'); END",
    );
    await old.customStatement('PRAGMA user_version = 70');
    await old.close();

    final target = AppDatabase(NativeDatabase(file));
    await expectLater(target.customSelect('SELECT 1').get(), throwsA(anything));
    await target.close();

    final inspection = v70.DatabaseAtV70(NativeDatabase(file));
    addTearDown(inspection.close);
    expect(
      (await inspection.customSelect('PRAGMA user_version').getSingle())
          .read<int>('user_version'),
      70,
    );
    for (final (table, newColumns) in [
      ('accounts', ['currency_code']),
      ('amortization_plans', ['currency_code']),
      ('transactions', ['currency_code', 'base_amount_minor']),
      ('transaction_lines', ['currency_code', 'base_amount_minor']),
      ('entries', ['currency_code', 'base_amount_minor']),
      (
        'commercial_insurances',
        ['coverage_currency_code', 'premium_currency_code'],
      ),
      (
        'social_contribution_records',
        [
          'contribution_base_currency_code',
          'contribution_amount_currency_code',
        ],
      ),
    ]) {
      final columns =
          (await inspection.customSelect('PRAGMA table_info($table)').get())
              .map((row) => row.read<String>('name'));
      for (final column in newColumns) {
        expect(columns, isNot(contains(column)));
      }
    }
    expect(
      await inspection
          .customSelect(
            "SELECT name FROM sqlite_master WHERE name = 'transaction_booking_rates'",
          )
          .get(),
      isEmpty,
    );
    expect(
      (await inspection
              .customSelect('SELECT balance_minor FROM accounts')
              .getSingle())
          .read<int>('balance_minor'),
      -1234,
    );
    expect(
      (await inspection
              .customSelect('SELECT primary_amount_minor FROM transactions')
              .getSingle())
          .read<int>('primary_amount_minor'),
      123,
    );
    expect(
      (await inspection
              .customSelect(
                'SELECT coverage_amount_minor FROM commercial_insurances',
              )
              .getSingle())
          .read<int>('coverage_amount_minor'),
      0,
    );
    expect(
      await inspection
          .customSelect(
            "SELECT value FROM app_metadata WHERE key = 'ledger.base_currency'",
          )
          .get(),
      isEmpty,
    );
  });
}
