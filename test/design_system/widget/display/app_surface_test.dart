import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/display.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

void main() {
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
      await tester.pump(const Duration(milliseconds: 150));
      expect(
        tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale,
        AppDisplayTokens.pressedSurfaceScale,
      );
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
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
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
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
    final idle = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('打开')),
    );
    await tester.pump();
    final pressed = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    expect(pressed.duration, Duration.zero);
    expect(pressed.decoration, isNot(idle.decoration));
    expect(tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale, 1);
    await gesture.up();
    await tester.pump();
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
    expect(find.byType(AnimatedScale), findsNothing);
  });
}
