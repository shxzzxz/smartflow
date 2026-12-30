import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  Future<void> render(
    WidgetTester tester,
    num value, {
    String Function(num)? formatter,
    SfNumberAnimation animation = SfNumberAnimation.roll,
    SfNumberDirection direction = SfNumberDirection.auto,
    bool reduce = false,
    bool animateOnMount = false,
    String? semanticsLabel,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduce),
          child: Center(
            child: SfRollingNumber(
              value: value,
              formatter: formatter,
              animation: animation,
              direction: direction,
              textStyle: const TextStyle(fontSize: 24),
              animateOnMount: animateOnMount,
              semanticsLabel: semanticsLabel,
            ),
          ),
        ),
      ),
    ),
  );

  Finder inside(Type type) => find.descendant(
    of: find.byType(SfRollingNumber),
    matching: find.byType(type),
  );

  testWidgets(
    'rolls only changed places and announces the latest complete value',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final format = NumberFormat('#,##0.00', 'en_US');
      await render(tester, 12568, formatter: format.format);
      expect(inside(FractionalTranslation), findsNothing);
      final point = tester.getTopLeft(find.text('.'));
      await render(tester, 12589, formatter: format.format);
      await tester.pump(const Duration(milliseconds: 40));
      expect(inside(FractionalTranslation), findsNWidgets(4));
      expect(tester.getTopLeft(find.text('.')), point);
      expect(find.bySemanticsLabel('12,589.00'), findsOneWidget);
      expect(find.bySemanticsLabel('12,568.00'), findsNothing);
      await tester.pumpAndSettle();
      expect(inside(FractionalTranslation), findsNothing);
      semantics.dispose();
    },
  );

  testWidgets('supports carry, signs, separators and rapid reversals', (
    tester,
  ) async {
    final format = NumberFormat('#,##0.00', 'en_US');
    for (final value in [99, 100, 1000, 999, 9.99, 10, -100, 100, -100]) {
      await render(tester, value, formatter: format.format);
      await tester.pump(const Duration(milliseconds: 18));
      expect(find.bySemanticsLabel(format.format(value)), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpAndSettle();
    expect(find.text('-'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(4));
    expect(inside(FractionalTranslation), findsNothing);
  });

  testWidgets('respects direction, fade and reduced motion mid-transition', (
    tester,
  ) async {
    await render(tester, 1, animateOnMount: true);
    expect(inside(FractionalTranslation), findsOneWidget);
    await tester.pumpAndSettle();
    await render(tester, 2, direction: SfNumberDirection.down);
    await tester.pump(const Duration(milliseconds: 40));
    final incoming = find.ancestor(
      of: find.text('2'),
      matching: inside(FractionalTranslation),
    );
    expect(
      tester.widget<FractionalTranslation>(incoming).translation.dy,
      lessThan(0),
    );
    await render(tester, 2, reduce: true);
    expect(inside(FractionalTranslation), findsNothing);
    expect(find.text('1'), findsNothing);
    await render(tester, 3, animation: SfNumberAnimation.fade);
    await tester.pump(const Duration(milliseconds: 40));
    for (final translation in tester.widgetList<FractionalTranslation>(
      inside(FractionalTranslation),
    )) {
      expect(translation.translation, Offset.zero);
    }
    await render(
      tester,
      4,
      animation: SfNumberAnimation.none,
      semanticsLabel: '四笔',
    );
    expect(inside(FractionalTranslation), findsNothing);
    expect(find.bySemanticsLabel('四笔'), findsOneWidget);
  });
}
