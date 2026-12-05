import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../domain/ledger/entity/entry.dart';
import '../../database/app_database.dart';

Entry mapEntry(EntryRow row) => Entry(
  id: row.id,
  transactionId: row.transactionId,
  accountId: row.accountId,
  direction: row.direction,
  amount: Money(
    currency: Currency.parse(row.currencyCode),
    minorUnits: row.amountMinor,
  ),
  baseAmount: Money(
    currency: ledgerBaseCurrency,
    minorUnits: row.baseAmountMinor,
  ),
);
