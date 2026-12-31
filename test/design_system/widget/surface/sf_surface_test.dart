import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/display.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  double scale(WidgetTester tester) => tester
      .widget<Transform>(
        find
            .descendant(
              of: find.byType(SfSurface),
              matching: find.byType(Transform),
            )
            .last,
      )
      .transform
      .entry(0, 0);

  Color tint(WidgetTester tester) => tester
      .widget<ColoredBox>(
        find
            .descendant(
              of: find.byType(SfSurface),
              matching: find.byType(ColoredBox),
            )
            .last,
      )
      .color;

  Future<void> pump(
    WidgetTester tester, {
    required VoidCallback onTap,
    bool enabled = true,
    bool reduceMotion = false,
    SfPressFeedback feedback = SfPressFeedback.scale,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: Center(
            child: SfSurface(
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
      expect(
        scale(tester),
        closeTo(AppDisplayTokens.pressedSurfaceScale, .002),
      );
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
    await tester.tap(find.byType(SfSurface));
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
    final idle = tint(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('打开')),
    );
    await tester.pump();
    expect(tint(tester), isNot(idle));
    expect(scale(tester), 1);
    await gesture.up();
    await tester.pump();
    expect(tint(tester), idle);
    expect(taps, 1);
  });

  testWidgets('changing motion during a press keeps the gesture and tint', (
    tester,
  ) async {
    var taps = 0;
    void tap() => taps++;
    await pump(tester, onTap: tap);
    final idle = tint(tester);
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('打开')),
    );
    await tester.pump();
    await tester.pump(AppMotion.durationFast ~/ 3);
    final intermediate = tint(tester);
    await pump(tester, onTap: tap, reduceMotion: true);
    expect(scale(tester), 1);
    expect(tint(tester), isNot(intermediate));
    expect(tint(tester), isNot(idle));
    await gesture.up();
    await tester.pump();
    expect(tint(tester), idle);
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
          body: SfSurface(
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
        of: find.byType(SfSurface),
        matching: find.byType(Transform),
      ),
      findsNothing,
    );
  });

  testWidgets(
    'changing material preserves content and high contrast removes blur',
    (tester) async {
      Future<void> show(
        SfSurfaceFinish material, {
        bool backdrop = true,
        bool contrast = false,
      }) => tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(highContrast: contrast),
            child: SfSurface(
              style: SfSurfaceStyle(
                material: material,
                materialBackdrop: backdrop,
              ),
              child: const TextField(),
            ),
          ),
        ),
      );
      await show(SfSurfaceFinish.flat);
      await tester.enterText(find.byType(TextField), '家庭账本');
      final state = tester.state(find.byType(EditableText));
      await show(SfSurfaceFinish.glass);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      await show(SfSurfaceFinish.frosted, backdrop: false);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsNothing);
      await show(SfSurfaceFinish.frosted);
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsOneWidget);
      await show(SfSurfaceFinish.frosted, contrast: true);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(tester.state(find.byType(EditableText)), same(state));
      expect(find.text('家庭账本'), findsOneWidget);
    },
  );

  testWidgets('tilt follows the contact and long press only dispatches once', (
    tester,
  ) async {
    var taps = 0;
    var holds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SfCard(
            onTap: () => taps++,
            onLongPress: () => holds++,
            pressFeedback: SfPressFeedback.tilt,
            child: const SizedBox(width: 180, height: 60),
          ),
        ),
      ),
    );
    final surface = find.byType(SfSurface);
    final transform = find
        .descendant(of: surface, matching: find.byType(Transform))
        .first;
    final gesture = await tester.startGesture(
      tester.getCenter(surface) + const Offset(40, 5),
    );
    await tester.pump();
    await tester.pump(AppMotion.durationStandard);
    expect(tester.widget<Transform>(transform).transform.entry(2, 0), isNot(0));
    await tester.pump(const Duration(milliseconds: 500));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(holds, 1);
    expect(taps, 0);
    expect(tester.widget<Transform>(transform).transform.entry(2, 0), 0);
  });

  testWidgets(
    'sink restores the shadow and scale when a drag cancels the press',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: SfCard(
              onTap: () => taps++,
              pressFeedback: SfPressFeedback.sink,
              child: const SizedBox(width: 160, height: 64),
            ),
          ),
        ),
      );
      final surface = find.byType(SfSurface);
      double shadowBlur() => tester
          .widgetList<DecoratedBox>(
            find.descendant(of: surface, matching: find.byType(DecoratedBox)),
          )
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((box) => box.boxShadow != null)
          .boxShadow!
          .first
          .blurRadius;
      final idle = shadowBlur();
      final gesture = await tester.startGesture(tester.getCenter(surface));
      await tester.pumpAndSettle();
      expect(scale(tester), closeTo(AppDisplayTokens.sunkSurfaceScale, .002));
      expect(shadowBlur(), lessThan(idle));
      await gesture.moveBy(const Offset(0, 100));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(scale(tester), 1);
      expect(shadowBlur(), idle);
      expect(taps, 0);
    },
  );
}
