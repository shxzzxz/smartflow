import '../../../core/money/currency.dart';

/// Accounting units shared by all books in one financial dataset.
class LedgerConfiguration {
  const LedgerConfiguration({required this.baseCurrency});

  final Currency baseCurrency;
}
