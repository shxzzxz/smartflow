import '../../../../domain/ledger/valobj/ledger_configuration.dart';

export '../../../../domain/ledger/valobj/ledger_configuration.dart';

abstract interface class LedgerConfigurationQuery {
  Future<LedgerConfiguration> read();
}
