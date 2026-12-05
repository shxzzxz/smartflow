import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/infrastructure/database/app_database.dart';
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
      await old.close();
      final db = AppDatabase(schema.newConnection());
      addTearDown(db.close);
      await verifier.migrateAndValidate(db, 71);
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
}
