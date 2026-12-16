import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/display/app_metric.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/widget/finance/money_text.dart';

void main() {
  testWidgets(
    'composes money content without replacing its financial rendering',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AppMetric(
              label: '金额',
              value: const MoneyText(
                money: Money(minorUnits: 12345, currency: Currency.cny),
              ),
              labelPosition: AppMetricLabelPosition.below,
            ),
          ),
        ),
      );
      expect(find.byType(MoneyText), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('金额')).dy,
        greaterThan(tester.getTopLeft(find.byType(MoneyText)).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wraps text content and its unit at large text in narrow space', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const SizedBox(
              width: 160,
              child: AppMetric(
                label: '较长的指标说明',
                value: Text('支持文本指标自然换行'),
                unit: '项',
                supportingText: '额外说明',
                alignment: CrossAxisAlignment.center,
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('项'), findsOneWidget);
    expect(find.text('额外说明'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
