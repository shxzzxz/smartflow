import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/booking_rates.dart';
import '../../../domain/ledger/entity/transaction.dart';
import '../../../domain/ledger/valobj/transaction_ownership.dart';
import '../../database/app_database.dart';

Transaction mapTransaction(
  TransactionRow row, {
  required BookingRates bookingRates,
}) {
  return Transaction(
    id: row.id,
    bookId: row.bookId,
    businessPurpose: row.businessPurpose,
    occurredAt: row.occurredAt,
    postedAt: row.postedAt,
    primaryAmount: Money(
      minorUnits: row.primaryAmountMinor,
      currency: Currency.parse(row.currencyCode),
    ),
    baseAmount: Money(
      minorUnits: row.baseAmountMinor,
      currency: bookingRates.baseCurrency,
    ),
    bookingRates: bookingRates,
    counterpartyId: row.counterpartyId,
    note: row.note,
    parentTransactionId: row.parentTransactionId,
    isExcludedFromStats: row.isExcludedFromStats,
    isExcludedFromBudget: row.isExcludedFromBudget,
    sourceKind: row.sourceKind,
    ownership: row.ownerType == null
        ? null
        : TransactionOwnership(
            ownerType: row.ownerType!,
            ownerId: row.ownerId!,
          ),
  );
}
