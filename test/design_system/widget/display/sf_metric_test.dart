import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/widget/finance/money_text.dart';

void main() {
  testWidgets('aligns the unit to the value baseline in inline layout', (
    tester,
  ) async {
    const valueKey = ValueKey('metric-value');
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 260,
              child: SfMetric(
                label: '余额',
                value: Text('8,000.00', key: valueKey),
                unit: '元',
                layout: SfMetricLayout.inline,
              ),
            ),
          ),
        ),
      ),
    );
    final value = find.byKey(valueKey);
    final unit = find.text('元');
    double baseline(Finder finder) {
      final box = tester.renderObject<RenderBox>(finder);
      return tester.getTopLeft(finder).dy +
          box.getDryBaseline(box.constraints, TextBaseline.alphabetic)!;
    }

    expect(baseline(value), closeTo(baseline(unit), .01));
    expect(
      tester.getTopLeft(value).dx,
      greaterThan(tester.getTopRight(find.text('余额')).dx),
    );
  });

  testWidgets(
    'composes money content without replacing its financial rendering',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SfMetric(
              label: '金额',
              value: const MoneyText(
                money: Money(minorUnits: 12345, currency: Currency.cny),
              ),
              layout: SfMetricLayout.labelBelow,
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
              child: SfMetric(
                label: '较长的指标说明',
                value: Text('支持文本指标自然换行'),
                unit: '项',
                supporting: Text('额外说明'),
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
