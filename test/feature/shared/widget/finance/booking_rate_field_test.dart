import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rational/rational.dart';
import 'package:smartflow/application/shared/financial_data/cross_rate.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/widget/finance/booking_rate_field.dart';

void main() {
  testWidgets(
    'an offline confirmation survives a quote refresh until explicitly replaced',
    (tester) async {
      CrossRate? quote;
      Rational? pinned;
      late StateSetter refresh;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                refresh = setState;
                return BookingRateField(
                  original: Money.parse('108', currency: Currency.usd),
                  base: Currency.cny,
                  quote: quote,
                  pinned: pinned,
                  onChanged: (r) => setState(() => pinned = r),
                );
              },
            ),
          ),
        ),
      );
      expect(find.text('设置 CNY 本位币金额'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('booking-base-amount')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(SfTextField), '722');
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(pinned.toString(), '361/54');
      refresh(
        () => quote = (
          rate: Rational.fromInt(7),
          originalDate: DateTime(2026, 1, 1),
          baseDate: null,
        ),
      );
      await tester.pump();
      expect(find.text('722.00 CNY'), findsOneWidget);
      await tester.tap(find.text('采用参考汇率'));
      await tester.pump();
      expect(find.text('756.00 CNY'), findsOneWidget);
    },
  );
}
