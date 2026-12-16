import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';

void main() {
  testWidgets(
    'reducing motion clears outgoing content and keeps loading disabled',
    (tester) async {
      var actions = 0;
      Future<void> pump(bool loading, {bool reduceMotion = false}) =>
          tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(disableAnimations: reduceMotion),
                  child: AppSubmitButton(
                    label: '确认',
                    loading: loading,
                    onPressed: () => actions++,
                  ),
                ),
              ),
            ),
          );
      await pump(false);
      await pump(true);
      await tester.pump(AppMotion.durationFast ~/ 2);
      await pump(false);
      await pump(true, reduceMotion: true);
      expect(find.text('确认'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byType(FilledButton));
      expect(actions, 0);
      await pump(false, reduceMotion: true);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      await tester.tap(find.byType(FilledButton));
      expect(actions, 1);
    },
  );

  testWidgets(
    'retains the submission label and tone while loading without allowing repeat actions',
    (tester) async {
      var actions = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: AppSubmitButton(
              label: '提交申请',
              loading: true,
              tone: AppSubmitButtonTone.danger,
              onPressed: () => actions++,
            ),
          ),
        ),
      );
      expect(find.text('提交申请'), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      final context = tester.element(find.byType(AppSubmitButton));
      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(indicator.color, Theme.of(context).colorScheme.onError);
      await tester.tap(find.byType(FilledButton));
      expect(actions, 0);
    },
  );

  testWidgets('grows for long text and preserves explicit disabled behavior', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const SizedBox(
              width: 180,
              child: AppSubmitButton(label: '确认并继续下一步操作', onPressed: null),
            ),
          ),
        ),
      ),
    );
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    expect(
      tester.getSize(find.byType(FilledButton)).height,
      greaterThanOrEqualTo(48),
    );
    expect(tester.takeException(), isNull);
  });
}
