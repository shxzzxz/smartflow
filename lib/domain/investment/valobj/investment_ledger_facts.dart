import '../../../core/money/currency.dart';

class InvestmentLedgerAccount {
  const InvestmentLedgerAccount({
    required this.id,
    required this.currency,
    required this.investmentSettlement,
    required this.fundSettlement,
  });
  final String id;
  final Currency currency;
  final bool investmentSettlement;
  final bool fundSettlement;
}

class InvestmentLedgerFacts {
  const InvestmentLedgerFacts({
    required this.bookExists,
    required this.account,
    required this.externalAccount,
  });
  final bool bookExists;
  final InvestmentLedgerAccount? account;
  final InvestmentLedgerAccount? externalAccount;
}
