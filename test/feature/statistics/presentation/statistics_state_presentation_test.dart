import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/statistics/presentation/statistics_state_presentation.dart';

void main() {
  test('builds current account structure', () {
    final accountsById = {
      'cash': _account('cash', '现金', AccountType.asset),
      'receivable': _account('receivable', '应收', AccountType.asset),
      'loan': _account('loan', '贷款', AccountType.liability),
      'overpaid-card': _account('overpaid-card', '信用卡', AccountType.liability),
    };
    final presentation = buildStatisticsStatePresentation(
      asOf: DateTime(2026, 10, 18),
      balance: BalanceReport(
        comparison: const BalanceSheetComparison(
          current: BalanceSheetSnapshot(
            assets: Money(minorUnits: 10000, currency: Currency.cny),
            liabilities: Money(minorUnits: 1500, currency: Currency.cny),
          ),
          previous: BalanceSheetSnapshot(
            assets: Money(minorUnits: 9000, currency: Currency.cny),
            liabilities: Money(minorUnits: 1800, currency: Currency.cny),
          ),
        ),
        trend: const [],
        accounts: const [
          AccountMetric(
            accountId: 'cash',
            accountType: AccountType.asset,
            amountMinor: 7000,

            currency: Currency.cny,
          ),
          AccountMetric(
            accountId: 'receivable',
            accountType: AccountType.asset,
            amountMinor: 3000,

            currency: Currency.cny,
          ),
          AccountMetric(
            accountId: 'loan',
            accountType: AccountType.liability,
            amountMinor: 2000,

            currency: Currency.cny,
          ),
          AccountMetric(
            accountId: 'overpaid-card',
            accountType: AccountType.liability,
            amountMinor: -500,

            currency: Currency.cny,
          ),
        ],
      ),
      accountsById: accountsById,
    );
    expect(presentation.assetAccounts.map((item) => item.title), ['现金', '应收']);
    expect(presentation.liabilityAccounts.map((item) => item.title), [
      '贷款',
      '信用卡',
    ]);
    expect(
      presentation.totalAssets,
      const Money(minorUnits: 10000, currency: Currency.cny),
    );
    expect(
      presentation.totalLiabilities,
      const Money(minorUnits: 1500, currency: Currency.cny),
    );
  });

  test('maps application installment statistics into presentation', () {
    final presentation = buildStatisticsInstallmentsPresentation(
      statistics: InstallmentStatisticsReadModel(
        asOf: DateTime(2026, 10, 18),
        contracts: const [
          InstallmentContractStatisticsReadModel(
            contractId: 'high-rate',
            contractName: '消费贷',
            liabilityAccountId: 'loan',
            remainingPrincipal: Money(
              minorUnits: 10000,
              currency: Currency.cny,
            ),
            remainingInterest: Money(minorUnits: 1000, currency: Currency.cny),
            remainingTotal: Money(minorUnits: 11100, currency: Currency.cny),
            xirr: .18,
          ),
          InstallmentContractStatisticsReadModel(
            contractId: 'large-balance',
            contractName: '房贷',
            liabilityAccountId: 'loan',
            remainingPrincipal: Money(
              minorUnits: 50000,
              currency: Currency.cny,
            ),
            remainingInterest: Money(minorUnits: 2500, currency: Currency.cny),
            remainingTotal: Money(minorUnits: 52500, currency: Currency.cny),
            xirr: .05,
          ),
          InstallmentContractStatisticsReadModel(
            contractId: 'usd-contract',
            contractName: '美元贷款',
            liabilityAccountId: 'usd-loan',
            remainingPrincipal: Money(
              minorUnits: 50000,
              currency: Currency.usd,
            ),
            remainingInterest: Money(minorUnits: 250, currency: Currency.usd),
            remainingTotal: Money(minorUnits: 50250, currency: Currency.usd),
            xirr: .07,
          ),
        ],
        currencySummaries: [
          InstallmentCurrencyStatisticsReadModel(
            currency: Currency.cny,
            remainingPrincipal: const Money(
              minorUnits: 60000,
              currency: Currency.cny,
            ),
            remainingInterest: const Money(
              minorUnits: 3500,
              currency: Currency.cny,
            ),
            remainingTotal: const Money(
              minorUnits: 63600,
              currency: Currency.cny,
            ),
            overdueTotal: const Money(minorUnits: 1100, currency: Currency.cny),
            monthlyCashflow: [
              InstallmentMonthlyStatisticsReadModel(
                month: DateTime(2026, 10),
                principal: Money.zero(Currency.cny),
                interest: Money.zero(Currency.cny),
                fee: Money.zero(Currency.cny),
                total: Money.zero(Currency.cny),
              ),
              InstallmentMonthlyStatisticsReadModel(
                month: DateTime(2026, 11),
                principal: Money(minorUnits: 9000, currency: Currency.cny),
                interest: Money(minorUnits: 900, currency: Currency.cny),
                fee: Money(minorUnits: 100, currency: Currency.cny),
                total: Money(minorUnits: 10000, currency: Currency.cny),
              ),
              InstallmentMonthlyStatisticsReadModel(
                month: DateTime(2026, 12),
                principal: Money(minorUnits: 50000, currency: Currency.cny),
                interest: Money(minorUnits: 2500, currency: Currency.cny),
                fee: Money(minorUnits: 0, currency: Currency.cny),
                total: Money(minorUnits: 52500, currency: Currency.cny),
              ),
            ],
          ),
          InstallmentCurrencyStatisticsReadModel(
            currency: Currency.usd,
            remainingPrincipal: const Money(
              minorUnits: 50000,
              currency: Currency.usd,
            ),
            remainingInterest: const Money(
              minorUnits: 250,
              currency: Currency.usd,
            ),
            remainingTotal: const Money(
              minorUnits: 50250,
              currency: Currency.usd,
            ),
            overdueTotal: Money.zero(Currency.usd),
            monthlyCashflow: const [],
          ),
        ],
      ),
      accountsById: {
        'loan': _account('loan', '贷款', AccountType.liability),
        'usd-loan': _account('usd-loan', '美元贷款账户', AccountType.liability),
      },
    );

    expect(presentation.currencyGroups.map((group) => group.currency), [
      Currency.cny,
      Currency.usd,
    ]);
    final cny = presentation.currencyGroups.first;
    final usd = presentation.currencyGroups.last;
    expect(cny.compositionItems.map((item) => item.contractId), [
      'large-balance',
      'high-rate',
    ]);
    expect(
      cny.remainingPrincipal,
      const Money(minorUnits: 60000, currency: Currency.cny),
    );
    expect(
      cny.remainingInterest,
      const Money(minorUnits: 3500, currency: Currency.cny),
    );
    expect(
      cny.remainingTotal,
      const Money(minorUnits: 63600, currency: Currency.cny),
    );
    expect(
      cny.overdueTotal,
      const Money(minorUnits: 1100, currency: Currency.cny),
    );
    expect(cny.cashflowMonths, hasLength(3));
    expect(cny.cashflowMonths.first.month, DateTime(2026, 10));
    expect(cny.cashflowMonths[1].total.minorUnits, 10000);
    expect(cny.cashflowMonths[2].interestAndFee.minorUnits, 2500);
    expect(usd.compositionItems.single.contractId, 'usd-contract');
    expect(usd.remainingTotal.currency, Currency.usd);

    final byTotal = sortStatisticsInstallmentCompositionItems(
      cny.compositionItems,
      StatisticsInstallmentCompositionMetric.total,
    );
    expect(byTotal.first.contractId, 'large-balance');
  });
}

Account _account(String id, String name, AccountType type) {
  return Account(
    id: id,
    name: name,
    type: type,
    balance: const Money(minorUnits: 0, currency: Currency.cny),
  );
}
