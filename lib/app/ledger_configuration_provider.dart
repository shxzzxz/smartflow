import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/ledger/configuration/query/ledger_configuration_query.dart';
import '../core/money/currency.dart';

/// Loaded from the database before constructing the application.
final ledgerConfigurationProvider = Provider<LedgerConfiguration>(
  (ref) => throw StateError('Ledger configuration must be loaded at startup.'),
);

final ledgerBaseCurrencyProvider = Provider<Currency>(
  (ref) => ref.watch(ledgerConfigurationProvider).baseCurrency,
);
