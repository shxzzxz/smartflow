import '../../../application/ledger/configuration/query/ledger_configuration_query.dart';
import '../../../core/money/currency.dart';
import '../../database/app_database.dart';

class DriftLedgerConfigurationQuery implements LedgerConfigurationQuery {
  const DriftLedgerConfigurationQuery(this._database);

  final AppDatabase _database;

  @override
  Future<LedgerConfiguration> read() async {
    final row = await (_database.select(
      _database.appMetadata,
    )..where((row) => row.key.equals('ledger.base_currency'))).getSingle();
    return LedgerConfiguration(baseCurrency: Currency.parse(row.value));
  }
}
