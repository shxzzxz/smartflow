import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/statistics/presentation/statistics_period_presentation.dart';
import 'package:smartflow/feature/statistics/presentation/statistics_presentation.dart';

void main() {
  test('fills missing cashflow dates for a statistics range', () {
    final presentation = buildStatisticsCashflowTrend(
      StatisticsRangeReport(
        from: DateTime(2026, 1, 1),
        until: DateTime(2026, 1, 4),
        cashflow: const CashflowSummary(
          income: Money(minorUnits: 2000, currency: Currency.cny),
          expense: Money(minorUnits: 700, currency: Currency.cny),
        ),
        dailySummaries: [
          DailyCashflowSummary(
            date: DateTime(2026, 1, 2),
            income: const Money(minorUnits: 2000, currency: Currency.cny),
            expense: const Money(minorUnits: 700, currency: Currency.cny),
          ),
        ],
        categories: const [],
        tags: const [],
        balanceTrend: const [],
      ),
    );

    expect(presentation.dailySummaries.map((item) => item.date), [
      DateTime(2026, 1, 1),
      DateTime(2026, 1, 2),
      DateTime(2026, 1, 3),
    ]);
    expect(presentation.dailySummaries.first.net.minorUnits, 0);
    expect(presentation.dailySummaries[1].net.minorUnits, 1300);
    expect(presentation.dailySummaries.last.net.minorUnits, 0);
  });

  test('maps a comparison period onto summary, dates and category rows', () {
    final report = StatisticsRangeReport(
      from: DateTime(2026, 1, 1),
      until: DateTime(2026, 1, 4),
      cashflow: const CashflowSummary(
        income: Money(minorUnits: 2000, currency: Currency.cny),
        expense: Money(minorUnits: 900, currency: Currency.cny),
      ),
      dailySummaries: [
        DailyCashflowSummary(
          date: DateTime(2026, 1, 2),
          income: const Money(minorUnits: 2000, currency: Currency.cny),
          expense: const Money(minorUnits: 900, currency: Currency.cny),
        ),
      ],
      categories: [
        CategoryMetricGroup(
          id: 'food',
          name: '餐饮',
          iconKey: null,
          accountType: AccountType.expense,
          total: const Money(minorUnits: 900, currency: Currency.cny),
          items: const [
            CategoryMetricItem(
              id: 'food',
              name: '餐饮',
              iconKey: null,
              isUnsubdivided: true,
              amount: Money(minorUnits: 900, currency: Currency.cny),
            ),
          ],
        ),
      ],
      tags: const [],
      balanceTrend: const [],
      comparison: StatisticsRangeComparisonReport(
        from: DateTime(2025, 12, 1),
        until: DateTime(2025, 12, 4),
        cashflow: const CashflowSummary(
          income: Money(minorUnits: 1000, currency: Currency.cny),
          expense: Money(minorUnits: 500, currency: Currency.cny),
        ),
        dailySummaries: [
          DailyCashflowSummary(
            date: DateTime(2025, 12, 2),
            income: const Money(minorUnits: 1000, currency: Currency.cny),
            expense: const Money(minorUnits: 500, currency: Currency.cny),
          ),
        ],
        categories: [
          CategoryMetricGroup(
            id: 'food',
            name: '餐饮',
            iconKey: null,
            accountType: AccountType.expense,
            total: const Money(minorUnits: 500, currency: Currency.cny),
            items: const [
              CategoryMetricItem(
                id: 'food',
                name: '餐饮',
                iconKey: null,
                isUnsubdivided: true,
                amount: Money(minorUnits: 500, currency: Currency.cny),
              ),
            ],
          ),
        ],
        tags: const [],
      ),
    );
    final cashflow = buildStatisticsCashflowTrend(report);
    final overview = buildStatisticsOverview(
      report,
      dailySummaries: cashflow.dailySummaries,
    );
    final comparison = buildStatisticsComparison(report, label: '环比');
    final categories = buildStatisticsCategoryAnalysis(
      report,
      comparisonLabel: '环比',
    );

    expect(comparison?.label, '环比');
    expect(comparison?.until, DateTime(2025, 12, 4));
    expect(overview.cashflowComparison.expenseChange.delta.minorUnits, 400);
    expect(
      categories.expenseCategories.single.comparisonAmount?.minorUnits,
      500,
    );
    expect(comparison?.dailySummaries.map((item) => item.date), [
      DateTime(2025, 12, 1),
      DateTime(2025, 12, 2),
      DateTime(2025, 12, 3),
    ]);
  });

  test('keeps zero-value dates in daily cashflow chart buckets', () {
    final buckets = buildStatisticsCashflowBuckets([
      DailyCashflowSummary(
        date: DateTime(2026, 1, 1),
        income: const Money(minorUnits: 0, currency: Currency.cny),
        expense: const Money(minorUnits: 0, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 2),
        income: const Money(minorUnits: 2000, currency: Currency.cny),
        expense: const Money(minorUnits: 700, currency: Currency.cny),
      ),
    ]);

    expect(buckets.map((item) => item.label), ['1/1', '1/2']);
    expect(buckets.first.incomeMinor, 0);
    expect(buckets.first.expenseMinor, 0);
    expect(buckets.last.incomeMinor, 2000);
    expect(buckets.last.expenseMinor, 700);
  });

  test('groups daily cashflow into calendar months for year charts', () {
    final buckets = buildStatisticsCashflowBuckets([
      DailyCashflowSummary(
        date: DateTime(2026, 1, 1),
        income: const Money(minorUnits: 1000, currency: Currency.cny),
        expense: const Money(minorUnits: 200, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 31),
        income: const Money(minorUnits: 500, currency: Currency.cny),
        expense: const Money(minorUnits: 300, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 2, 1),
        income: const Money(minorUnits: 800, currency: Currency.cny),
        expense: const Money(minorUnits: 100, currency: Currency.cny),
      ),
    ], grouping: StatisticsTimeGrouping.month);

    expect(buckets.map((item) => item.label), ['1月', '2月']);
    expect(buckets.first.incomeMinor, 1500);
    expect(buckets.first.expenseMinor, 500);
    expect(buckets.last.incomeMinor, 800);
    expect(buckets.last.expenseMinor, 100);
  });

  test('groups custom-range cashflow into seven-day buckets', () {
    final buckets = buildStatisticsCashflowBuckets([
      DailyCashflowSummary(
        date: DateTime(2026, 1, 1),
        income: const Money(minorUnits: 1000, currency: Currency.cny),
        expense: const Money(minorUnits: 0, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 7),
        income: const Money(minorUnits: 0, currency: Currency.cny),
        expense: const Money(minorUnits: 300, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 8),
        income: const Money(minorUnits: 200, currency: Currency.cny),
        expense: const Money(minorUnits: 50, currency: Currency.cny),
      ),
    ], grouping: StatisticsTimeGrouping.week);

    expect(buckets.map((item) => item.label), ['1/1', '1/8']);
    expect(buckets.first.incomeMinor, 1000);
    expect(buckets.first.expenseMinor, 300);
    expect(buckets.last.incomeMinor, 200);
    expect(buckets.last.expenseMinor, 50);
  });

  test('scopes weekly axis labels with their month', () {
    final buckets = buildStatisticsCashflowBuckets([
      DailyCashflowSummary(
        date: DateTime(2026, 1, 8),
        income: const Money(minorUnits: 200, currency: Currency.cny),
        expense: const Money(minorUnits: 50, currency: Currency.cny),
      ),
    ], grouping: StatisticsTimeGrouping.week);

    expect(buckets.single.label, '1/8');
  });

  test('includes short years on weekly buckets across a year boundary', () {
    final buckets = buildStatisticsCashflowBuckets([
      DailyCashflowSummary(
        date: DateTime(2025, 12, 31),
        income: const Money(minorUnits: 100, currency: Currency.cny),
        expense: const Money(minorUnits: 0, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 7),
        income: const Money(minorUnits: 200, currency: Currency.cny),
        expense: const Money(minorUnits: 0, currency: Currency.cny),
      ),
    ], grouping: StatisticsTimeGrouping.week);

    expect(buckets.map((item) => item.label), ['25/12/31', '26/1/7']);
  });

  test('labels monthly buckets across a year boundary', () {
    final buckets = buildStatisticsCashflowBuckets([
      DailyCashflowSummary(
        date: DateTime(2025, 12, 31),
        income: const Money(minorUnits: 100, currency: Currency.cny),
        expense: const Money(minorUnits: 0, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 1),
        income: const Money(minorUnits: 200, currency: Currency.cny),
        expense: const Money(minorUnits: 0, currency: Currency.cny),
      ),
    ], grouping: StatisticsTimeGrouping.month);

    expect(buckets.map((item) => item.label), ['25/12', '26/1']);
    expect(
      buckets.map(
        (item) => StatisticsTimeGrouping.month.tooltipLabelFor(item.date),
      ),
      ['2025年12月', '2026年1月'],
    );
  });

  test('maps exclusive balance snapshots to their natural month end', () {
    final buckets = buildStatisticsBalanceTrendBuckets([
      BalanceTrendPoint(
        date: DateTime(2026, 1, 1),
        assets: const Money(minorUnits: 1000, currency: Currency.cny),
        liabilities: const Money(minorUnits: 200, currency: Currency.cny),
      ),
      BalanceTrendPoint(
        date: DateTime(2026, 1, 2),
        assets: const Money(minorUnits: 1100, currency: Currency.cny),
        liabilities: const Money(minorUnits: 200, currency: Currency.cny),
      ),
      BalanceTrendPoint(
        date: DateTime(2026, 2, 1),
        assets: const Money(minorUnits: 1500, currency: Currency.cny),
        liabilities: const Money(minorUnits: 300, currency: Currency.cny),
      ),
      BalanceTrendPoint(
        date: DateTime(2026, 3, 1),
        assets: const Money(minorUnits: 1200, currency: Currency.cny),
        liabilities: const Money(minorUnits: 400, currency: Currency.cny),
      ),
    ], grouping: StatisticsTimeGrouping.month);

    expect(buckets.map((item) => item.label), ['1月', '2月']);
    expect(buckets.first.assets.minorUnits, 1500);
    expect(buckets.first.liabilities.minorUnits, 300);
    expect(buckets.last.netAssets.minorUnits, 800);
  });

  test('provides display copy for statistics controls', () {
    expect(StatisticsTimeGrouping.day.description, contains('按日'));
  });

  test('selects secondary categories and calculates their share', () {
    const food = StatisticsBreakdownItem(
      id: 'food',
      title: '餐饮',
      accountType: AccountType.expense,
      amount: Money(minorUnits: 1000, currency: Currency.cny),
      progress: 1,
      children: [
        StatisticsBreakdownItem(
          id: 'dining',
          title: '聚餐',
          accountType: AccountType.expense,
          amount: Money(minorUnits: 750, currency: Currency.cny),
          progress: 1,
        ),
        StatisticsBreakdownItem(
          id: 'snack',
          title: '零食',
          accountType: AccountType.expense,
          amount: Money(minorUnits: 250, currency: Currency.cny),
          progress: .33,
        ),
      ],
    );

    final items = selectStatisticsCategoryItems([food], secondary: true);

    expect(items.map((item) => item.title), ['聚餐', '零食']);
    expect(statisticsCategoryShare(items.first, items), .75);
  });

  test('does not turn a net-negative refunded category into spending', () {
    const refunded = StatisticsBreakdownItem(
      id: 'refund',
      title: '退款后分类',
      accountType: AccountType.expense,
      amount: Money(minorUnits: -200, currency: Currency.cny),
      progress: 0,
    );
    const food = StatisticsBreakdownItem(
      id: 'food',
      title: '餐饮',
      accountType: AccountType.expense,
      amount: Money(minorUnits: 800, currency: Currency.cny),
      progress: 1,
    );

    expect(statisticsCategoryMagnitude(refunded), 0);
    expect(statisticsCategoryShare(refunded, [refunded, food]), 0);
    expect(statisticsCategoryShare(food, [refunded, food]), 1);
  });

  test('renormalizes secondary category progress across parents', () {
    StatisticsBreakdownItem parent(
      String id,
      List<StatisticsBreakdownItem> children,
    ) {
      return StatisticsBreakdownItem(
        id: id,
        title: id,
        accountType: AccountType.expense,
        amount: Money(
          minorUnits: children.fold(0, (sum, c) => sum + c.amount.minorUnits),
          currency: Currency.cny,
        ),
        progress: 1,
        children: children,
      );
    }

    StatisticsBreakdownItem child(String id, int minor, double progress) {
      return StatisticsBreakdownItem(
        id: id,
        title: id,
        accountType: AccountType.expense,
        amount: Money(minorUnits: minor, currency: Currency.cny),
        progress: progress,
      );
    }

    final items = selectStatisticsCategoryItems([
      // 各父分类内 progress 均以本组最大值归一，混排后需要重算。
      parent('food', [child('dining', 400, 1)]),
      parent('travel', [child('flight', 800, 1), child('hotel', 200, .25)]),
    ], secondary: true);

    expect(items.map((item) => item.id), ['flight', 'dining', 'hotel']);
    expect(items.map((item) => item.progress), [1, .5, .25]);
  });

  test('folds categories beyond the series slot cap into an other slice', () {
    final items = [
      for (var i = 0; i < 10; i++)
        StatisticsBreakdownItem(
          id: 'c$i',
          title: '分类$i',
          accountType: AccountType.expense,
          amount: Money(minorUnits: 1000 - i * 10, currency: Currency.jpy),
          progress: 0,
        ),
    ];

    final slices = buildStatisticsDonutSlices(items);

    expect(slices.length, statisticsSeriesSlotCount);
    expect(slices.take(7).map((slice) => slice.isOther), everyElement(false));
    expect(slices.last.isOther, isTrue);
    expect(slices.last.title, '其他');
    expect(slices.last.valueMinor, 930 + 920 + 910);
    expect(
      slices.map((slice) => slice.amount.currency),
      everyElement(Currency.jpy),
    );
    expect(slices.last.amount.format(), '2760');
  });

  test('keeps donut slices unfolded at or below the slot cap', () {
    final items = [
      for (var i = 0; i < statisticsSeriesSlotCount; i++)
        StatisticsBreakdownItem(
          id: 'c$i',
          title: '分类$i',
          accountType: AccountType.expense,
          amount: Money(minorUnits: 100, currency: Currency.cny),
          progress: 0,
        ),
    ];

    final slices = buildStatisticsDonutSlices(items);

    expect(slices.length, statisticsSeriesSlotCount);
    expect(slices.map((slice) => slice.isOther), everyElement(false));
  });

  test('derives cashflow kpis from daily summaries', () {
    final kpis = buildStatisticsCashflowKpis([
      DailyCashflowSummary(
        date: DateTime(2026, 1, 1),
        income: const Money(minorUnits: 3000, currency: Currency.cny),
        expense: const Money(minorUnits: 1000, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 2),
        income: const Money(minorUnits: 0, currency: Currency.cny),
        expense: const Money(minorUnits: 500, currency: Currency.cny),
      ),
    ], currency: Currency.cny);

    expect(kpis.dailyAverageExpense.minorUnits, 750);
    expect(kpis.dailyAverageIncome.minorUnits, 1500);
    expect(kpis.maxDailyExpense.minorUnits, 1000);
  });

  test('averages weekday expense by weekday occurrences', () {
    // 2026-01-05 与 2026-01-12 都是周一，2026-01-06 是周二。
    final buckets = buildStatisticsWeekdayExpenseBuckets([
      DailyCashflowSummary(
        date: DateTime(2026, 1, 5),
        income: const Money(minorUnits: 0, currency: Currency.cny),
        expense: const Money(minorUnits: 1000, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 12),
        income: const Money(minorUnits: 0, currency: Currency.cny),
        expense: const Money(minorUnits: 500, currency: Currency.cny),
      ),
      DailyCashflowSummary(
        date: DateTime(2026, 1, 6),
        income: const Money(minorUnits: 0, currency: Currency.cny),
        expense: const Money(minorUnits: 300, currency: Currency.cny),
      ),
    ]);

    expect(buckets.length, 7);
    expect(buckets.first.label, '周一');
    expect(buckets.first.averageExpenseMinor, 750);
    expect(buckets[1].averageExpenseMinor, 300);
    expect(buckets.last.dayCount, 0);
    expect(buckets.last.averageExpenseMinor, 0);
  });
}
