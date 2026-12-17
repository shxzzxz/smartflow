import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';

void main() {
  testWidgets(
    'renders a compact icon and label action with shared typography',
    (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 100,
                child: SfButton(
                  label: '较长的操作文案',
                  onPressed: () => tapped = true,
                  leading: const Icon(RemixIcons.refresh_line),
                  style: SfButtonDefaults.inline,
                ),
              ),
            ),
          ),
        ),
      );

      final context = tester.element(find.text('较长的操作文案'));
      final text = tester.widget<Text>(find.text('较长的操作文案'));
      final icon = IconTheme.of(
        tester.element(find.byIcon(RemixIcons.refresh_line)),
      );
      final style = tester.widget<TextButton>(find.byType(TextButton)).style!;

      expect(style.textStyle!.resolve({}), context.appTextStyles.actionLabel);
      expect(text.maxLines, 1);
      expect(text.overflow, TextOverflow.ellipsis);
      expect(icon.size, 20);
      expect(
        style.padding!.resolve({}),
        const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      );

      await tester.tap(find.byType(SfButton));
      expect(tapped, isTrue);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('keyboard activates a narrow danger action with its full name', (
    tester,
  ) async {
    var actions = 0;
    final theme = AppTheme.dark();
    const label = '删除已选中的全部记录';
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: SizedBox(
              width: 96,
              child: SfButton(
                label: label,
                onPressed: () => actions++,
                leading: const Icon(Icons.delete),
                style: const SfButtonStyle.borderless(
                  colors: SfButtonDefaults.danger,
                  size: SfButtonSize.small,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(TextButton)),
      isSemantics(
        label: label,
        isButton: true,
        isEnabled: true,
        isFocused: true,
        hasTapAction: true,
      ),
    );
    expect(
      DefaultTextStyle.of(tester.element(find.text(label))).style.color,
      theme.colorScheme.error,
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(actions, 1);
  });

  testWidgets('keeps a disabled action visible and ignores taps', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SfButton(
            label: '暂不可操作',
            onPressed: null,
            leading: Icon(RemixIcons.refresh_line),
            style: SfButtonDefaults.inline,
          ),
        ),
      ),
    );

    final action = tester.widget<SfButton>(find.byType(SfButton));
    expect(action.onPressed, isNull);
    expect(
      tester.getSemantics(find.byType(TextButton)),
      isSemantics(
        label: '暂不可操作',
        isButton: true,
        isEnabled: false,
        hasTapAction: false,
      ),
    );
    expect(find.text('暂不可操作'), findsOneWidget);
    await tester.tap(find.byType(SfButton));
    expect(tester.takeException(), isNull);
  });
}
