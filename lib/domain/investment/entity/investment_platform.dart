import '../../../core/error/app_exception.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../valobj/investment_account.dart';
import '../valobj/investment_error_code.dart';
import 'investment_product.dart';

/// Owns the platform's account identities. Account balances remain ledger
/// facts and are never changed here.
class InvestmentPlatform {
  InvestmentPlatform({
    required this.id,
    required this.name,
    this.archived = false,
    List<InvestmentAccount> accounts = const [],
  }) : _accounts = List.unmodifiable(accounts);

  factory InvestmentPlatform.create({
    required String id,
    required String name,
  }) {
    if (name.trim().isEmpty) invalidInvestment();
    return InvestmentPlatform(id: id, name: name.trim());
  }

  final String id;
  final String name;
  final bool archived;
  final List<InvestmentAccount> _accounts;
  List<InvestmentAccount> get accounts => List.unmodifiable(_accounts);

  static const defaultCurrencies = {Currency.cny, Currency.hkd, Currency.usd};

  void ensureActive() {
    if (archived) throw BusinessException(InvestmentErrorCode.unavailable);
  }

  bool hasAccount(Currency currency) =>
      _accounts.any((a) => a.currency == currency);

  static void ensureOpeningCash(Currency currency, Money cash) {
    if (cash.currency != currency || cash.minorUnits < 0) invalidInvestment();
  }

  InvestmentPlatform addAccount(
    String accountId,
    Currency currency,
    Money cash,
  ) {
    ensureActive();
    ensureOpeningCash(currency, cash);
    if (hasAccount(currency)) return this;
    return _copy(
      accounts: [
        ..._accounts,
        InvestmentAccount(
          id: accountId,
          platformId: id,
          currency: currency,
          balance: cash,
          archived: false,
        ),
      ],
    );
  }

  InvestmentPlatform setArchived(bool value) => _copy(archived: value);

  InvestmentPlatform rename(String value) {
    final name = value.trim();
    if (name.isEmpty) invalidInvestment();
    return _copy(name: name);
  }

  InvestmentAccount requireWritableAccount(InvestmentProduct product) {
    ensureActive();
    final account = _accounts
        .where((a) => a.currency == product.currency && !a.archived)
        .firstOrNull;
    if (account == null) {
      throw BusinessException(InvestmentErrorCode.unavailable);
    }
    return account;
  }

  InvestmentPlatform _copy({
    String? name,
    bool? archived,
    List<InvestmentAccount>? accounts,
  }) => InvestmentPlatform(
    id: id,
    name: name ?? this.name,
    archived: archived ?? this.archived,
    accounts: List.unmodifiable(accounts ?? _accounts),
  );
}
