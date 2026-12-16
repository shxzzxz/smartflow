import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';

void main() {
  testWidgets('yen entry and keypad accept only whole units', (tester) async {
    final controller = TextEditingController(text: '10');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        home: Scaffold(
          body: MoneyPlainFormRow(
            label: 'JPY',
            controller: controller,
            currency: Currency.jpy,
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(EditableText), '10.5');
    expect(controller.text, '10');
    expect(appendMoneyInputText('10', '.', currency: Currency.jpy), '10');
    expect(
      validatePositiveMoneyText('10.5', currency: Currency.jpy),
      isNotNull,
    );
    expect(parseMoneyMinorUnitsOrNull('123', currency: Currency.jpy), 123);
  });
  testWidgets('keeps the amount value vertically centered with its label', (
    tester,
  ) async {
    final controller = TextEditingController(text: '7000');
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        home: Scaffold(
          body: MoneyPlainFormRow(
            label: '本金',
            controller: controller,
            currency: Currency.cny,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(EditableText));
    await tester.pump();

    expect(find.byTooltip('清空本金'), findsOneWidget);
    final labelCenter = tester.getCenter(find.text('本金'));
    final valueCenter = tester.getCenter(find.text('7000'));

    expect((labelCenter.dy - valueCenter.dy).abs(), lessThan(1));
  });

  testWidgets('shows the clear action only for the focused money row', (
    tester,
  ) async {
    final principalController = TextEditingController(text: '7000');
    final interestController = TextEditingController(text: '20.1');
    addTearDown(principalController.dispose);
    addTearDown(interestController.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        home: Scaffold(
          body: Column(
            children: [
              MoneyPlainFormRow(
                key: const ValueKey('principal'),
                label: '本金',
                controller: principalController,
                currency: Currency.cny,
              ),
              MoneyPlainFormRow(
                key: const ValueKey('interest'),
                label: '利息',
                controller: interestController,
                currency: Currency.cny,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byTooltip('清空本金'), findsNothing);
    expect(find.byTooltip('清空利息'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('principal')),
        matching: find.byType(EditableText),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('清空本金'), findsOneWidget);
    expect(find.byTooltip('清空利息'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('interest')),
        matching: find.byType(EditableText),
      ),
    );
    await tester.pump();

    expect(find.byTooltip('清空本金'), findsNothing);
    expect(find.byTooltip('清空利息'), findsOneWidget);
  });

  testWidgets('clears a prefilled money input from the trailing action', (
    tester,
  ) async {
    final controller = TextEditingController(text: '200.1');
    addTearDown(controller.dispose);
    String? changedText;

    await tester.pumpWidget(
      MaterialApp(
        theme: SmartFlowTheme.light(),
        home: Scaffold(
          body: MoneyPlainFormRow(
            label: '实收金额',
            controller: controller,
            onChanged: (value) => changedText = value,
            currency: Currency.cny,
          ),
        ),
      ),
    );

    await tester.tap(find.byType(EditableText));
    await tester.pump();

    expect(find.text('200.1'), findsOneWidget);
    expect(find.byTooltip('清空实收金额'), findsOneWidget);

    await tester.tap(find.byTooltip('清空实收金额'));
    await tester.pump();

    expect(controller.text, isEmpty);
    expect(changedText, isEmpty);
    expect(find.byTooltip('清空实收金额'), findsNothing);
  });
}
