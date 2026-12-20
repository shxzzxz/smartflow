import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets(
    'unmatched, empty and disabled options never substitute a different value',
    (tester) async {
      final changes = <int>[];
      var actions = 0;
      Future<void> pump(int value, {bool empty = false}) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SfSelectMenu<int>(
                value: value,
                placeholder: '选择周期',
                onChanged: changes.add,
                options: empty
                    ? const []
                    : const [
                        SfSelectOption(value: 1, label: '按月'),
                        SfSelectOption(value: 2, label: '按年', enabled: false),
                      ],
                actions: empty
                    ? const []
                    : [
                        SfMenuItem.action(
                          label: '管理',
                          onPressed: () => actions++,
                        ),
                      ],
              ),
            ),
          ),
        ),
      );
      await pump(3, empty: true);
      await tester.tap(find.text('选择周期'));
      await tester.pumpAndSettle();
      expect(find.byType(MenuItemButton), findsNothing);
      await pump(3);
      expect(find.text('按月'), findsNothing);
      await tester.tap(find.text('选择周期'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('按年'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('管理'));
      await tester.pumpAndSettle();
      expect(actions, 1);
      await pump(1);
      await tester.pumpAndSettle();
      await tester.tap(find.text('按月'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, '按月'));
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      expect(find.byType(MenuItemButton), findsNothing);
    },
  );

  testWidgets(
    'long options scroll to selection and match trigger width with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(1.6),
              disableAnimations: true,
            ),
            child: Scaffold(
              body: Center(
                child: SizedBox(
                  width: 316,
                  child: SfSelectMenu<int>(
                    value: 27,
                    expanded: true,
                    matchTriggerWidth: true,
                    tooltip: '选择',
                    onChanged: (_) {},
                    options: [
                      for (var i = 0; i < 30; i++)
                        SfSelectOption(
                          value: i,
                          label: '列表第 $i 项',
                          description: '说明文字可换行',
                          leading: const Icon(Icons.folder_outlined),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byTooltip('选择'));
      await tester.pumpAndSettle();
      final selected = find.widgetWithText(MenuItemButton, '列表第 27 项');
      expect(selected.hitTestable(), findsOneWidget);
      expect(tester.getSize(selected).width, 304);
      expect(tester.takeException(), isNull);
    },
  );

  for (final nested in [false, true]) {
    testWidgets(
      'nullable option is selectable and dismissal does not change it: nested=$nested',
      (tester) async {
        final changes = <int?>[];
        const options = [
          SfSelectOption<int?>(value: null, label: '不限'),
          SfSelectOption<int?>(value: 2026, label: '2026 年'),
        ];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Center(
                child: nested
                    ? SfPopupMenu.icon(
                        icon: const Icon(Icons.more_vert),
                        tooltip: '设置',
                        items: [
                          SfMenuItem.select<int?>(
                            label: '年份',
                            value: 2026,
                            options: options,
                            onChanged: changes.add,
                          ),
                        ],
                      )
                    : SfSelectMenu<int?>(
                        value: 2026,
                        options: options,
                        tooltip: '年份',
                        onChanged: changes.add,
                      ),
              ),
            ),
          ),
        );
        if (nested) {
          await tester.tap(find.byTooltip('设置'));
          await tester.pumpAndSettle();
        }
        await tester.tap(nested ? find.text('年份') : find.byTooltip('年份'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('不限'));
        await tester.pumpAndSettle();
        expect(changes, [null]);
        await tester.tap(nested ? find.text('年份') : find.byTooltip('年份'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(5, 5));
        await tester.pumpAndSettle();
        expect(changes, [null]);
      },
    );
  }

  testWidgets('select menu exposes the current value and updates it', (
    tester,
  ) async {
    var selected = 1;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                return SfSelectMenu<int>.custom(
                  value: selected,
                  options: const [
                    SfSelectOption(value: 0, label: '灵敏'),
                    SfSelectOption(value: 1, label: '标准'),
                    SfSelectOption(value: 2, label: '稳妥'),
                  ],
                  tooltip: '选择灵敏度',
                  onChanged: (value) => setState(() => selected = value),
                  triggerBuilder: (context, option, open, onPressed) =>
                      TextButton(
                        onPressed: onPressed,
                        child: Text(option!.label),
                      ),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(find.text('标准'), findsOneWidget);

    await tester.tap(find.byTooltip('选择灵敏度'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('稳妥'));
    await tester.pumpAndSettle();

    expect(selected, 2);
    expect(find.text('稳妥'), findsOneWidget);
  });
}
