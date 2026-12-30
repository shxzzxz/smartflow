import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
    home: Scaffold(body: Center(child: child)),
  );

  final add = find.byIcon(Icons.add_rounded);
  final subtract = find.byIcon(Icons.remove_rounded);

  testWidgets('uses the supplied value and clamps partial steps at both ends', (
    tester,
  ) async {
    final changes = <int>[];
    Future<void> pump(int value) => tester.pumpWidget(
      host(
        SfStepper(
          value: value,
          min: -1,
          max: 3,
          step: 4,
          onChanged: changes.add,
        ),
      ),
    );
    await pump(1);
    await tester.tap(add);
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(subtract);
    await pump(-1);
    await tester.tap(subtract);
    await pump(3);
    await tester.tap(add);
    expect(changes, [3, -1]);
  });

  testWidgets(
    'holding repeats from the latest value and stops on release or cancel',
    (tester) async {
      var value = 0;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, update) => SfStepper(
              value: value,
              onChanged: (next) => update(() => value = next),
            ),
          ),
        ),
      );
      for (final cancel in [false, true]) {
        final initial = value;
        final gesture = await tester.startGesture(tester.getCenter(add));
        await tester.pump(kLongPressTimeout);
        await tester.pump(const Duration(milliseconds: 200));
        expect(value, greaterThan(initial + 1));
        final beforeRelease = value;
        if (cancel) {
          await gesture.cancel();
        } else {
          await gesture.up();
        }
        await tester.pump(const Duration(seconds: 1));
        expect(value, beforeRelease);
      }
    },
  );

  testWidgets(
    'a held button stops at the bound and stays stopped after re-enabling',
    (tester) async {
      final changes = <int>[];
      Future<void> pump(int value, {bool enabled = true}) => tester.pumpWidget(
        host(
          SfStepper(
            value: value,
            max: 5,
            enabled: enabled,
            onChanged: changes.add,
          ),
        ),
      );
      await pump(4);
      final gesture = await tester.startGesture(tester.getCenter(add));
      await tester.pump(kLongPressTimeout);
      await pump(5);
      await pump(2);
      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      expect(changes, [5]);
      await pump(2, enabled: false);
      await tester.tap(add);
      await tester.longPress(subtract);
      expect(changes, [5]);
    },
  );

  testWidgets('keyboard and assistive actions use the same available steps', (
    tester,
  ) async {
    var value = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, update) => SfStepper(
            semanticLabel: '数量',
            autofocus: true,
            value: value,
            min: 0,
            max: 3,
            step: 2,
            onChanged: (next) => update(() => value = next),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final label = find.bySemanticsLabel('数量');
    expect(
      tester.getSemantics(label),
      isSemantics(
        value: '0',
        increasedValue: '2',
        hasIncreaseAction: true,
        hasDecreaseAction: false,
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(value, 2);
    tester.semantics.increase(find.semantics.byLabel('数量'));
    await tester.pump();
    expect(
      tester.getSemantics(label),
      isSemantics(
        value: '3',
        decreasedValue: '1',
        hasIncreaseAction: false,
        hasDecreaseAction: true,
      ),
    );
    tester.semantics.decrease(find.semantics.byLabel('数量'));
    await tester.pump();
    expect(value, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(value, 0);
    await tester.pumpWidget(
      host(const SfStepper(semanticLabel: '数量', value: 2, onChanged: null)),
    );
    expect(
      tester.getSemantics(label),
      isSemantics(
        value: '2',
        isEnabled: false,
        hasIncreaseAction: false,
        hasDecreaseAction: false,
      ),
    );
  });

  testWidgets(
    'a compact trailing control keeps both targets usable with large text',
    (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        host(
          MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 260,
              child: SfListItem(
                title: '数值',
                trailing: SfStepper(
                  size: SfStepperSize.small,
                  value: 999,
                  onChanged: changes.add,
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('数值'));
      await tester.tapAt(tester.getCenter(subtract) + const Offset(0, 21));
      await tester.tapAt(tester.getCenter(add) - const Offset(0, 21));
      expect(changes, [998, 1000]);
    },
  );
}
