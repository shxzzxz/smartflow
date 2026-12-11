import '../../../core/money/booking_rates.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../valobj/investment_ledger_facts.dart';
import '../valobj/investment_posting.dart';

abstract interface class InvestmentLedgerPort {
  Future<String> createAccount(
    String platformName,
    Currency currency,
    Money openingCash,
    BookingRates rates,
  );
  Future<void> setArchived(String accountId, bool archived);
  Future<InvestmentLedgerFacts> settlementFacts({
    required String bookId,
    required String accountId,
    String? externalAccountId,
  });
  Future<String> post(InvestmentPosting posting);
  Future<void> delete(String transactionId);
}
