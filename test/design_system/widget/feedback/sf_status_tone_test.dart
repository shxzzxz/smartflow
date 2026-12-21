import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('data labels use the same typography, tone and minimum heights', (
    tester,
  ) async {
    for (final size in SfLabelSize.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: SfLabel.fromData(
                data: const SfLabelData(
                  label: '进行中',
                  tone: SfStatusTone.primary,
                ),
                size: size,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final context = tester.element(find.text('进行中'));
      final style = DefaultTextStyle.of(context).style;
      expect(style.fontSize, [10, 12, 13][size.index]);
      expect(style.color, Theme.of(context).colorScheme.primary);
      expect(
        tester.getSize(find.byType(SfLabel)).height,
        [16, 20, 24][size.index],
      );
    }
  });

  testWidgets('maps semantic tones to theme colors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: SizedBox.shrink()),
      ),
    );

    final context = tester.element(find.byType(Scaffold));
    final colors = Theme.of(context).colorScheme;
    final extension = Theme.of(context).extension<AppThemeExtension>()!;

    expect(
      sfStatusToneColor(context, SfStatusTone.neutral),
      colors.onSurfaceVariant,
    );
    expect(sfStatusToneColor(context, SfStatusTone.primary), colors.primary);
    expect(sfStatusToneColor(context, SfStatusTone.info), extension.info);
    expect(sfStatusToneColor(context, SfStatusTone.success), extension.success);
    expect(sfStatusToneColor(context, SfStatusTone.warning), extension.warning);
    expect(sfStatusToneColor(context, SfStatusTone.danger), extension.danger);
  });
}
