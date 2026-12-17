import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';

void main() {
  for (final theme in [AppTheme.light(), AppTheme.dark()]) {
    testWidgets(
      'compact submit keeps its label and progress in ${theme.brightness}',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(2)),
                child: SizedBox(
                  width: 64,
                  height: 72,
                  child: SfButton(
                    label: '完成',
                    loading: true,
                    onPressed: null,
                    style: SfButtonStyle.primary(
                      size: SfButtonSize.small,
                      contentDirection: Axis.vertical,
                      padding: EdgeInsets.all(AppSpacing.space4),
                      spacing: AppSpacing.space4,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final button = find.byType(FilledButton);
        expect(
          tester.getSemantics(button),
          isSemantics(isButton: true, isEnabled: false, hasTapAction: false),
        );
        expect(find.bySemanticsLabel(RegExp('提交中')), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('完成')), findsOneWidget);
        expect(
          DefaultTextStyle.of(tester.element(find.text('完成'))).style.color,
          theme.colorScheme.onPrimary,
        );
        expect(tester.getSize(button), const Size(64, 72));
        expect(tester.takeException(), isNull);
      },
    );
  }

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
                  child: SfButton(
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
            body: SfButton(
              label: '提交申请',
              loading: true,
              onPressed: () => actions++,
              style: const SfButtonStyle.primary(
                colors: SfButtonDefaults.danger,
              ),
            ),
          ),
        ),
      );
      expect(find.text('提交申请'), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
      final context = tester.element(find.byType(SfButton));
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
              child: SfButton(label: '确认并继续下一步操作', onPressed: null),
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
