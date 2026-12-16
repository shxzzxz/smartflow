import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/shared/app_appearance_settings.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/time/month_key.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/budget/widget/budget_trend_chart.dart';

void main() {
  testWidgets('uses base currency precision for budget chart values', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(
          appearance: const AppAppearanceSettings(
            incomeColor: 0xFF9254DE,
            expenseColor: 0xFF1976D2,
          ),
        ),
        home: Scaffold(
          body: BudgetTrendChart(
            month: MonthKey(year: 2026, month: 4),
            progress: BudgetProgress(
              id: 'total',
              name: '总预算',
              budget: const Money(minorUnits: 1000, currency: Currency.jpy),
              spent: Money.zero(Currency.jpy),
              sortOrder: 0,
              trend: const [],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final chart = _lineChart(tester);
    final palette = AppThemeExtension.light();
    expect(chart.data.lineBarsData[0].color, palette.chart1);
    expect(chart.data.lineBarsData[1].color, palette.chart2);
    expect(
      chart.data.lineBarsData[0].spots.map((point) => point.y),
      everyElement(1000),
    );
    expect(
      chart.data.lineBarsData[1].spots.map((point) => point.y),
      everyElement(0),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'shows comparison curves by metric and fills visible periods to the longest month',
    (tester) async {
      tester.view.physicalSize = const Size(360, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final month = MonthKey(year: 2026, month: 4);
      final progress = BudgetProgress(
        id: 'total',
        name: '总预算',
        budget: const Money(minorUnits: 100000, currency: Currency.cny),
        spent: const Money(minorUnits: 30000, currency: Currency.cny),
        sortOrder: 0,
        trend: [
          BudgetTrendPoint(
            date: DateTime(2026, 4, 30),
            spent: const Money(minorUnits: 30000, currency: Currency.cny),
            remaining: const Money(minorUnits: 70000, currency: Currency.cny),
          ),
        ],
        previousMonthTrend: [
          BudgetTrendPoint(
            date: DateTime(2026, 3, 1),
            spent: const Money(minorUnits: 5000, currency: Currency.cny),
            remaining: const Money(minorUnits: 95000, currency: Currency.cny),
          ),
          BudgetTrendPoint(
            date: DateTime(2026, 3, 31),
            spent: const Money(minorUnits: 60000, currency: Currency.cny),
            remaining: const Money(minorUnits: 40000, currency: Currency.cny),
          ),
        ],
        previousYearTrend: [
          BudgetTrendPoint(
            date: DateTime(2025, 4, 15),
            spent: const Money(minorUnits: 20000, currency: Currency.cny),
            remaining: const Money(minorUnits: 80000, currency: Currency.cny),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SmartFlowTheme.light(),
          home: Scaffold(
            body: BudgetTrendChart(month: month, progress: progress),
          ),
        ),
      );

      expect(_lineChart(tester).data.lineBarsData, hasLength(2));
      expect(_lineChart(tester).data.lineBarsData.first.spots, hasLength(31));
      expect(
        find.byKey(const ValueKey('budget-trend-legend-budget')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('budget-trend-legend-previous-month')),
      );
      await tester.pumpAndSettle();

      var chart = _lineChart(tester);
      expect(chart.data.lineBarsData, hasLength(4));
      expect(
        chart.data.lineBarsData.every((bar) => bar.spots.length == 32),
        isTrue,
      );
      expect(chart.data.lineBarsData[3].spots.first.y, 0);
      expect(chart.data.lineBarsData[3].spots[1].y, 50);
      expect(chart.data.lineBarsData[1].spots.last.y, 400);
      final currentRemaining = chart.data.lineBarsData[0].spots;
      final currentSpent = chart.data.lineBarsData[2].spots;
      expect(currentRemaining[30].y, 700);
      expect(currentRemaining[31].y, currentRemaining[30].y);
      expect(currentSpent[30].y, 300);
      expect(currentSpent[31].y, currentSpent[30].y);

      await tester.tap(
        find.byKey(const ValueKey('budget-trend-legend-remaining')),
      );
      await tester.pumpAndSettle();
      expect(_lineChart(tester).data.lineBarsData, hasLength(2));

      await tester.tap(
        find.byKey(const ValueKey('budget-trend-legend-previous-month')),
      );
      await tester.tap(
        find.byKey(const ValueKey('budget-trend-legend-previous-year')),
      );
      await tester.pumpAndSettle();

      chart = _lineChart(tester);
      expect(chart.data.lineBarsData, hasLength(2));
      expect(
        chart.data.lineBarsData.where((bar) => bar.dashArray != null),
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

LineChart _lineChart(WidgetTester tester) {
  return tester.widget<LineChart>(find.byType(LineChart));
}
