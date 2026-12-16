import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_day_card.dart';

void main() {
  testWidgets('preserves negative daily expense totals for refunds', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        home: Scaffold(
          body: TransactionDayCard(
            group: TransactionDayGroup(
              date: DateTime(2026, 7, 22),
              rows: const [],
              incomeMinor: 0,
              expenseMinor: -3000,
              currency: Currency.cny,
            ),
          ),
        ),
      ),
    );

    expect(find.text('-30'), findsOneWidget);
    expect(find.text('30'), findsNothing);
  });

  testWidgets('shows the closing balance instead of daily cashflow totals', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        home: Scaffold(
          body: TransactionDayCard(
            group: TransactionDayGroup(
              date: DateTime(2026, 7, 22),
              rows: const [],
              incomeMinor: 0,
              expenseMinor: 3000,
              closingBalance: const Money(
                minorUnits: 87000,
                currency: Currency.cny,
              ),
              currency: Currency.cny,
            ),
            showDailyTotals: false,
          ),
        ),
      ),
    );

    expect(find.textContaining('余额'), findsOneWidget);
    expect(find.text('870'), findsOneWidget);
    expect(find.text('收入'), findsNothing);
    expect(find.text('支出'), findsNothing);
  });
}
