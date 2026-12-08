import 'package:riverpod_annotation/riverpod_annotation.dart' show Override;
import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/domain/ledger/valobj/ledger_configuration.dart';

Override testLedgerConfigurationOverride([Currency currency = Currency.cny]) =>
    ledgerConfigurationProvider.overrideWithValue(
      LedgerConfiguration(baseCurrency: currency),
    );
