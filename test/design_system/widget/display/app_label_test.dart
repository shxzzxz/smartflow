import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';

void main() {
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
                      for (final size in AppLabelSize.values)
                        for (final variant in AppLabelVariant.values)
                          AppLabel(
                            key: ValueKey('$size-$variant'),
                            label: label,
                            size: size,
                            variant: variant,
                            tone: AppLabelTone.primary,
                            leading: const Icon(Icons.bookmark_outline),
                          ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        for (final size in AppLabelSize.values) {
          for (final variant in AppLabelVariant.values) {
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
