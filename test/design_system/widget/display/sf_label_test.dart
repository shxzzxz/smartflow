import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('updates label width, material and motion preferences', (
    tester,
  ) async {
    Future<void> render(
      String text, {
      bool highContrast = false,
      bool reduce = false,
    }) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(
              highContrast: highContrast,
              disableAnimations: reduce,
            ),
            child: Center(
              child: SfLabel(
                label: text,
                tone: reduce ? SfStatusTone.danger : SfStatusTone.primary,
                style: const SfLabelStyle(material: SfSurfaceFinish.glass),
              ),
            ),
          ),
        ),
      ),
    );
    final label = find.byType(SfLabel);
    await render('短');
    final width = tester.getSize(label).width;
    expect(find.byType(BackdropFilter), findsOneWidget);
    await render('较长的内容');
    await tester.pump(const Duration(milliseconds: 60));
    final movingWidth = tester.getSize(label).width;
    expect(movingWidth, greaterThan(width));
    await render('较长的内容', highContrast: true, reduce: true);
    expect(tester.getSize(label).width, greaterThan(movingWidth));
    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('短'), findsNothing);
    expect(
      tester.widget<Text>(find.text('较长的内容')).style?.color,
      sfStatusToneColor(tester.element(label), SfStatusTone.danger),
    );
  });

  for (final dark in [false, true]) {
    testWidgets(
      'keeps long labels accessible at narrow width and large text ($dark)',
      (tester) async {
        final semantics = tester.ensureSemantics();
        const label = '较长的完整内容标注应在省略后仍然可以读出';
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? AppTheme.dark() : AppTheme.light(),
            home: Scaffold(
              body: MediaQuery(
                data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                child: SizedBox(
                  width: 120,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final size in SfLabelSize.values)
                        for (final variant in SfLabelVariant.values)
                          SfLabel(
                            key: ValueKey('$size-$variant'),
                            label: label,
                            size: size,
                            variant: variant,
                            tone: SfStatusTone.primary,
                            leading: const Icon(Icons.bookmark_outline),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        for (final size in SfLabelSize.values) {
          for (final variant in SfLabelVariant.values) {
            expect(
              tester.getSemantics(find.byKey(ValueKey('$size-$variant'))),
              matchesSemantics(label: label),
            );
          }
        }
        semantics.dispose();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
