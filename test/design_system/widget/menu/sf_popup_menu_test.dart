import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('returning from an inline submenu restores the scrolled parent', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(340, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SfPopupMenu.icon(
              tooltip: '更多',
              icon: const Icon(Icons.more_vert),
              style: const SfMenuStyle(maxHeight: 180),
              items: [
                for (var i = 0; i < 12; i++)
                  SfMenuItem.action(label: '项目 $i', onPressed: () {}),
                SfMenuItem.submenu(
                  label: '导出',
                  items: [SfMenuItem.action(label: '保存图片', onPressed: () {})],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('项目 1'), const Offset(0, -580));
    await tester.pumpAndSettle();
    final before = tester.getRect(find.text('导出').hitTestable());
    await tester.tap(find.text('导出'));
    await tester.pumpAndSettle();
    expect(find.text('保存图片'), findsOneWidget);
    await tester.tap(find.text('导出'));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('导出').hitTestable()), before);
  });

  testWidgets('keyboard navigation skips disabled items and activates once', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SfPopupMenu.icon(
              tooltip: '更多',
              icon: const Icon(Icons.more_vert),
              items: [
                const SfMenuItem.action(label: '不可用', onPressed: null),
                SfMenuItem.action(label: '保存', onPressed: () => calls++),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('保存'), findsNothing);
  });

  for (final width in [320.0, 800.0]) {
    testWidgets(
      'submenu adapts to $width and handles back one level at a time',
      (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var calls = 0;
        final changes = <bool>[];
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Align(
                alignment: Alignment.topRight,
                child: SfPopupMenu(
                  onOpenChanged: changes.add,
                  triggerBuilder: (context, open, press) =>
                      TextButton(onPressed: press, child: const Text('更多')),
                  items: [
                    SfMenuItem.action(label: '编辑', onPressed: () {}),
                    SfMenuItem.submenu(
                      label: '导出',
                      items: [
                        SfMenuItem.action(
                          label: '保存图片',
                          onPressed: () => calls++,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        Future<void> tap(String label) async {
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
        }

        await tap('更多');
        final origin = tester.getRect(find.text('编辑'));
        await tap('导出');
        expect(find.text('保存图片'), findsOneWidget);
        if (width == 320) {
          expect(find.text('编辑'), findsNothing);
          expect(
            tester.getRect(find.text('保存图片')).left,
            closeTo(origin.left, 1),
          );
        } else {
          expect(tester.getRect(find.text('编辑')), origin);
          expect(
            tester.getRect(find.text('保存图片')).right,
            lessThan(origin.left),
          );
        }
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('编辑'), findsOneWidget);
        expect(find.text('保存图片'), findsNothing);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
        expect(changes, [true, false]);
        await tap('更多');
        await tap('导出');
        await tap('保存图片');
        expect(calls, 1);
        expect(find.byType(MenuItemButton), findsNothing);
        expect(changes, [true, false, true, false]);
      },
    );
  }

  testWidgets(
    'reopening during exit cancels dismissal and outside tap is consumed',
    (tester) async {
      final changes = <bool>[];
      var outside = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                SfPopupMenu.icon(
                  icon: const Icon(Icons.more_vert),
                  tooltip: '更多',
                  onOpenChanged: changes.add,
                  items: [
                    SfMenuItem.action(
                      label: '置顶',
                      closeOnActivate: false,
                      onPressed: () {},
                    ),
                  ],
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => outside++,
                  child: const Text('背景按钮'),
                ),
              ],
            ),
          ),
        ),
      );
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byTooltip('更多'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 60));
      }
      await tester.pumpAndSettle();
      expect(changes, [true, false, true]);
      await tester.tap(find.text('置顶'));
      await tester.pumpAndSettle();
      expect(find.text('置顶'), findsOneWidget);
      await tester.tap(find.text('背景按钮'));
      await tester.pumpAndSettle();
      expect(outside, 0);
      expect(changes, [true, false, true, false]);
    },
  );

  testWidgets('opens a content-sized menu from its trigger', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SfPopupMenu.icon(
              tooltip: '更多',
              icon: const Icon(RemixIcons.more_2_fill),
              items: [SfMenuItem.action(label: '调整分类预算顺序', onPressed: () {})],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byType(MenuItemButton)).width,
      greaterThanOrEqualTo(AppComponentTokens.menuMinWidth - 12),
    );
  });

  testWidgets('toggle options update immediately and keep the menu open', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SfPopupMenu.icon(
              tooltip: '页面设置',
              icon: const Icon(RemixIcons.settings_3_line),
              items: [
                SfMenuItem.toggle(
                  label: '显示图例',
                  value: false,
                  onChanged: changes.add,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(SfPopupMenu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('显示图例'));
    await tester.pumpAndSettle();

    expect(changes, [true]);
    expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).value, isTrue);
    expect(
      tester.getSemantics(find.text('显示图例')),
      isSemantics(isToggled: true),
    );
    await tester.tapAt(tester.getCenter(find.byType(SfSwitch)));
    await tester.pumpAndSettle();
    expect(changes, [true, false]);
    expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).value, isFalse);
    expect(find.text('显示图例'), findsOneWidget);
  });

  testWidgets(
    'toggle options follow parent values and support disabled state',
    (tester) async {
      late StateSetter rebuild;
      var enabled = true;
      final changes = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                rebuild = setState;
                return Center(
                  child: SfPopupMenu.icon(
                    tooltip: '页面设置',
                    icon: const Icon(RemixIcons.settings_3_line),
                    items: [
                      SfMenuItem.toggle(
                        label: '显示图例',
                        value: false,
                        onChanged: enabled ? changes.add : null,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('页面设置'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('显示图例'));
      await tester.pumpAndSettle();
      expect(changes, [true]);
      expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).value, isTrue);

      rebuild(() {});
      await tester.pumpAndSettle();
      expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).value, isFalse);

      rebuild(() => enabled = false);
      await tester.pumpAndSettle();
      expect(
        tester.widget<MenuItemButton>(find.byType(MenuItemButton)).enabled,
        isFalse,
      );
      expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).onChanged, isNull);
      await tester.tap(find.text('显示图例'));
      await tester.pumpAndSettle();
      expect(changes, [true]);
      expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).value, isFalse);
      expect(find.text('显示图例'), findsOneWidget);
    },
  );

  testWidgets('action options invoke their command and close the menu', (
    tester,
  ) async {
    var invocationCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: SfPopupMenu.icon(
              tooltip: '更多',
              icon: const Icon(RemixIcons.more_2_fill),
              items: [
                SfMenuItem.action(
                  label: '调整顺序',
                  onPressed: () => invocationCount += 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('调整顺序'));
    await tester.pumpAndSettle();

    expect(invocationCount, 1);
    expect(find.text('调整顺序'), findsNothing);
  });

  testWidgets('action options support a disabled state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(
            child: SfPopupMenu.icon(
              tooltip: '更多',
              icon: Icon(RemixIcons.more_2_fill),
              items: [SfMenuItem.action(label: '暂不可用', onPressed: null)],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<MenuItemButton>(find.byType(MenuItemButton)).enabled,
      isFalse,
    );
  });

  testWidgets('choice options update their selection and keep the menu open', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                return SfPopupMenu.icon(
                  tooltip: '图表设置',
                  icon: const Icon(RemixIcons.settings_3_line),
                  items: [
                    SfMenuItem.choice(
                      label: '柱状图',
                      selected: selected == 0,
                      onPressed: () => setState(() => selected = 0),
                    ),
                    SfMenuItem.choice(
                      label: '曲线',
                      selected: selected == 1,
                      onPressed: () => setState(() => selected = 1),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('图表设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('曲线'));
    await tester.pumpAndSettle();

    expect(selected, 1);
    expect(find.text('曲线'), findsOneWidget);
    expect(find.byIcon(RemixIcons.check_line), findsOneWidget);
    expect(
      tester.getCenter(find.byIcon(RemixIcons.check_line)).dy,
      closeTo(tester.getCenter(find.text('曲线')).dy, 1),
    );
  });

  testWidgets('custom controls remain interactive without closing the menu', (
    tester,
  ) async {
    var selected = '低';
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Center(
            child: StatefulBuilder(
              builder: (context, setState) {
                return SfPopupMenu.icon(
                  tooltip: '页面设置',
                  icon: const Icon(RemixIcons.settings_3_line),
                  items: [
                    SfMenuItem.custom(
                      label: '下拉灵敏度',
                      child: TextButton(
                        onPressed: () => setState(() => selected = '高'),
                        child: Text(selected),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byTooltip('页面设置'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('低'));
    await tester.pumpAndSettle();

    expect(find.text('下拉灵敏度'), findsOneWidget);
    expect(find.text('高'), findsOneWidget);
  });

  group('SfMenuItem.select', () {
    testWidgets('selects an option without closing the settings menu', (
      tester,
    ) async {
      var selected = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) {
                  return SfPopupMenu.icon(
                    tooltip: '页面设置',
                    icon: const Icon(RemixIcons.settings_3_line),
                    items: [
                      SfMenuItem.select<int>(
                        label: '下拉灵敏度',
                        value: selected,
                        options: const [
                          SfSelectOption(value: 0, label: '灵敏'),
                          SfSelectOption(value: 1, label: '标准'),
                          SfSelectOption(value: 2, label: '稳妥'),
                        ],
                        onChanged: (value) => setState(() => selected = value),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byTooltip('页面设置'));
      await tester.pumpAndSettle();
      expect(find.text('下拉灵敏度'), findsOneWidget);
      expect(find.text('灵敏'), findsOneWidget);

      await tester.tap(find.text('下拉灵敏度'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('稳妥'));
      await tester.pumpAndSettle();

      expect(selected, 2);
      expect(find.text('下拉灵敏度'), findsOneWidget);
      expect(find.text('稳妥'), findsOneWidget);
    });
  });
}
