import '../../../application/analytics/analytics_query_api.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../core/money/money.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/booking_rates.dart';
import '../../../application/shared/financial_data/cross_rate.dart';
import '../../../application/shared/financial_data/parities.dart';
import '../view_model/account_view.dart';

class AccountSectionPresentation {
  AccountSectionPresentation({
    required this.id,
    required this.title,
    required List<AccountView> accounts,
  }) : accounts = List.unmodifiable(accounts);

  final String id;
  final String title;
  final List<AccountView> accounts;

  Money? valuationTotal({
    required Map<Currency, ExchangeQuote> quotes,
    required DateTime asOf,
  }) {
    var total = Money.zero(ledgerBaseCurrency);
    for (final account in accounts) {
      final balance = account.balance;
      if (balance.currency == ledgerBaseCurrency) {
        total = account.accountType == AccountType.liability
            ? total - balance
            : total + balance;
        continue;
      }
      final quote = referenceRate(
        original: balance.currency,
        base: ledgerBaseCurrency,
        asOf: asOf,
        quotes: quotes,
      );
      if (quote == null) return null;
      final value = BookingRates(ledgerBaseCurrency, {
        balance.currency: quote.rate,
      }).book(balance).baseAmount;
      total = account.accountType == AccountType.liability
          ? total - value
          : total + value;
    }
    return total;
  }

  Iterable<Money> get netTotals {
    final totals = <Currency, Money>{};
    for (final a in accounts) {
      final balance = a.balance;
      final old = totals[balance.currency] ?? Money.zero(balance.currency);
      totals[balance.currency] = a.accountType == AccountType.liability
          ? old - balance
          : old + balance;
    }
    return totals.isEmpty ? [Money.zero(ledgerBaseCurrency)] : totals.values;
  }
}

List<AccountSectionPresentation> buildActiveAccountSections(
  List<AccountView> accounts,
  AssetView view, {
  bool includeEmptyGroups = true,
}) => _buildAccountSections(accounts, view, includeEmptyGroups);

List<AccountSectionPresentation> buildArchivedAccountSections(
  List<AccountView> accounts,
  AssetView view,
) => _buildAccountSections(accounts, view, false);

List<AccountSectionPresentation> _buildAccountSections(
  List<AccountView> accounts,
  AssetView view,
  bool includeEmptyGroups,
) {
  final byId = {for (final account in accounts) account.id: account};
  final ordered = [
    for (final id in view.accountIds)
      if (byId.containsKey(id)) byId[id]!,
  ];
  final sections = <AccountSectionPresentation>[
    for (final group in view.groups)
      if (includeEmptyGroups ||
          ordered.any((account) => view.groupIdFor(account.id) == group.id))
        AccountSectionPresentation(
          id: group.id,
          title: group.name,
          accounts: ordered
              .where((account) => view.groupIdFor(account.id) == group.id)
              .toList(),
        ),
  ];
  final ungrouped = ordered
      .where((account) => view.groupIdFor(account.id) == null)
      .toList();
  if (ungrouped.isNotEmpty) {
    sections.add(
      AccountSectionPresentation(
        id: 'ungrouped',
        title: '未分组',
        accounts: ungrouped,
      ),
    );
  }
  return sections;
}
