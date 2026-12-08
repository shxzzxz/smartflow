import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/infrastructure/ledger/query/drift_ledger_configuration_query.dart';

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
}
