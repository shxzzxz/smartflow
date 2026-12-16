import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/display.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

void main() {
  double scale(WidgetTester tester) => tester
      .widget<Transform>(
        find
            .descendant(
              of: find.byType(AppSurface),
              matching: find.byType(Transform),
            )
            .first,
      )
      .transform
      .entry(0, 0);

  Decoration? decoration(WidgetTester tester) => tester
      .widget<Container>(
        find
            .descendant(
              of: find.byType(AppSurface),
              matching: find.byType(Container),
            )
            .first,
      )
      .decoration;

  Future<void> pump(
    WidgetTester tester, {
    required VoidCallback onTap,
    bool enabled = true,
    bool reduceMotion = false,
    AppSurfacePressFeedback feedback = AppSurfacePressFeedback.scale,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(
            child: AppSurface(
              key: const ValueKey('surface'),
              enabled: enabled,
              onTap: onTap,
              pressFeedback: feedback,
              child: const SizedBox(
                width: 200,
                height: 80,
                child: Center(child: Text('打开')),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  testWidgets(
    'restores pressed feedback on cancel without invoking the action',
    (tester) async {
      var taps = 0;
      await pump(tester, onTap: () => taps++);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const ValueKey('surface'))),
      );
      await tester.pump();
      await tester.pump(AppMotion.durationFast);
      expect(scale(tester), AppDisplayTokens.pressedSurfaceScale);
      await gesture.cancel();
      await tester.pump();
      await tester.pump(AppMotion.durationStandard ~/ 2);
      expect(
        scale(tester),
        inExclusiveRange(AppDisplayTokens.pressedSurfaceScale, 1),
      );
      await pump(tester, onTap: () => taps++, reduceMotion: true);
      expect(scale(tester), 1);
      expect(taps, 0);
      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    },
  );

  testWidgets('keeps a disabled surface readable and prevents its action', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pump(tester, onTap: () => taps++, enabled: false);
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(find.text('打开'), findsOneWidget);
    expect(scale(tester), 1);
    expect(
      tester.getSemantics(find.text('打开')),
      matchesSemantics(label: '打开', isButton: true, hasEnabledState: true),
    );
    semantics.dispose();
  });

  testWidgets('retains immediate press feedback with motion disabled', (
    tester,
  ) async {
    var taps = 0;
    await pump(tester, onTap: () => taps++, reduceMotion: true);
    final idle = decoration(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('打开')),
    );
    await tester.pump();
    expect(decoration(tester), isNot(idle));
    expect(scale(tester), 1);
    await gesture.up();
    await tester.pump();
    expect(decoration(tester), idle);
    expect(taps, 1);
  });

  testWidgets('changing motion during a press keeps the gesture and tint', (
    tester,
  ) async {
    var taps = 0;
    void tap() => taps++;
    await pump(tester, onTap: tap);
    final idle = decoration(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('打开')),
    );
    await tester.pump();
    await tester.pump(AppMotion.durationFast ~/ 3);
    final intermediate = decoration(tester);
    await pump(tester, onTap: tap, reduceMotion: true);
    expect(scale(tester), 1);
    expect(decoration(tester), isNot(intermediate));
    expect(decoration(tester), isNot(idle));
    await gesture.up();
    await tester.pump();
    expect(decoration(tester), idle);
    expect(taps, 1);
  });

  testWidgets('leaves static surface child actions independent', (
    tester,
  ) async {
    var first = 0;
    var second = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AppSurface(
            child: Row(
              children: [
                TextButton(onPressed: () => first++, child: const Text('第一项')),
                TextButton(onPressed: () => second++, child: const Text('第二项')),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('第二项'));
    expect(first, 0);
    expect(second, 1);
    expect(
      find.descendant(
        of: find.byType(AppSurface),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
  });
}
