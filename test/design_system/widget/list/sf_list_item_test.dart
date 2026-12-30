import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  for (final inForm in [false, true]) {
    testWidgets(
      'switch exposes a single action and reports each tap once (form=$inForm)',
      (tester) async {
        final changes = <bool>[];
        Future<void> pump(bool value, ValueChanged<bool>? onChanged) =>
            tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: inForm
                      ? SfFormItem.toggle(
                          label: '显示余额',
                          value: value,
                          onChanged: onChanged,
                        )
                      : SfListItem.toggle(
                          title: '显示余额',
                          value: value,
                          onChanged: onChanged,
                        ),
                ),
              ),
            );
        await pump(false, changes.add);
        await tester.tap(find.text('显示余额'));
        await pump(true, changes.add);
        expect(
          tester.getSemantics(find.text('显示余额')),
          isSemantics(isToggled: true, hasTapAction: true),
        );
        await tester.tap(find.byType(SfSwitch));
        await pump(true, null);
        await tester.tap(find.text('显示余额'), warnIfMissed: false);
        await tester.tap(find.byType(SfSwitch), warnIfMissed: false);
        expect(changes, [true, false]);
        expect(
          tester.getSemantics(find.text('显示余额')),
          isSemantics(isToggled: true, isEnabled: false, hasTapAction: false),
        );
      },
    );
  }

  testWidgets('base settings row renders shared content and handles row taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfListItem(
            title: '显示余额',
            description: '在账户列表中显示余额',
            onTap: () => taps++,
            trailing: const Text('开启'),
          ),
        ),
      ),
    );

    expect(find.text('显示余额'), findsOneWidget);
    expect(find.text('在账户列表中显示余额'), findsOneWidget);
    expect(find.text('开启'), findsOneWidget);
    expect(
      tester.getSize(find.byType(SfListItem)).height,
      greaterThanOrEqualTo(SfListItemSize.medium.minHeight),
    );

    await tester.tap(find.text('显示余额'));
    expect(taps, 1);
  });

  testWidgets('settings switch row toggles when its row is tapped', (
    tester,
  ) async {
    var enabled = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfListItem.toggle(
            title: '显示余额',
            description: '在列表中显示账户余额',
            value: enabled,
            onChanged: (value) => enabled = value,
          ),
        ),
      ),
    );

    await tester.tap(find.text('显示余额'));

    expect(enabled, isTrue);
  });

  testWidgets('settings select row shows its value and selects an option', (
    tester,
  ) async {
    var selected = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfListItem.select<int>(
            title: '下拉灵敏度',
            description: '调整首页下拉多远后松开即可新增交易',
            value: selected,
            options: const [
              SfSelectOption(value: 0, label: '灵敏'),
              SfSelectOption(value: 1, label: '标准'),
              SfSelectOption(value: 2, label: '稳妥'),
            ],
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.text('下拉灵敏度'), findsOneWidget);
    expect(find.text('灵敏'), findsOneWidget);
    expect(find.byIcon(RemixIcons.arrow_down_s_line), findsOneWidget);

    await tester.tap(find.text('下拉灵敏度'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('稳妥'));
    await tester.pumpAndSettle();

    expect(selected, 2);
  });

  testWidgets('settings select row keeps a 48dp target without description', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfListItem.select<int>(
            title: '主题',
            value: 0,
            options: const [SfSelectOption(value: 0, label: '跟随系统')],
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(SfSelectMenu<int>)).height,
      greaterThanOrEqualTo(AppComponentTokens.controlMinHeight),
    );
  });

  testWidgets('switch and select rows share the same base height', (
    tester,
  ) async {
    Future<void> pumpRows({String? description}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  SfListItem.toggle(
                    title: '导航栏文字',
                    description: description,
                    value: true,
                    onChanged: (_) {},
                  ),
                  SfListItem.select<int>(
                    title: '下拉灵敏度',
                    description: description,
                    value: 0,
                    options: const [SfSelectOption(value: 0, label: '标准')],
                    onChanged: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    for (final description in <String?>[null, '在底部导航图标下方显示文字标签']) {
      await pumpRows(description: description);
      final switchHeight = tester
          .getSize(find.widgetWithText(SfListItem, '导航栏文字'))
          .height;
      final selectHeight = tester
          .getSize(find.byType(SfSelectMenu<int>))
          .height;

      expect(
        switchHeight,
        greaterThanOrEqualTo(SfListItemSize.medium.minHeight),
      );
      expect(selectHeight, switchHeight);
    }
  });

  testWidgets('settings select menu aligns to the row end and flips upward', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomLeft,
            child: SizedBox(
              width: 320,
              child: SfListItem.select<int>(
                title: '下拉灵敏度',
                value: 0,
                options: const [
                  SfSelectOption(value: 0, label: '灵敏'),
                  SfSelectOption(value: 1, label: '标准'),
                  SfSelectOption(value: 2, label: '稳妥'),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    final trigger = tester.getRect(find.byType(SfSelectMenu<int>));
    await tester.tap(find.text('下拉灵敏度'));
    await tester.pumpAndSettle();

    final itemFinder = find.byType(MenuItemButton);
    final firstItem = tester.getRect(itemFinder.first);
    final lastItem = tester.getRect(itemFinder.last);
    expect(firstItem.right, closeTo(trigger.right - 6, 1));
    expect(lastItem.bottom, lessThanOrEqualTo(trigger.top));
  });
  testWidgets(
    'group aligns dividers with titles and preserves keyed children during reordering',
    (tester) async {
      const key = ValueKey('first');
      const item = SfListItem(
        key: key,
        title: '第一项',
        leading: Icon(Icons.book),
        style: SfListItemStyle(leadingWidth: 32),
      );
      const second = SfListItem(title: '第二项');
      Future<void> pump(List<Widget> rows) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SfListSection(children: rows)),
        ),
      );
      await pump([item, second]);
      final element = tester.element(find.byKey(key));
      final rule = find.descendant(
        of: find.byType(SfListDivider),
        matching: find.byType(ColoredBox),
      );
      expect(
        tester.getTopLeft(rule).dx,
        tester.getTopLeft(find.text('第一项')).dx,
      );
      await pump([second, item]);
      expect(tester.element(find.byKey(key)), same(element));
      expect(
        tester.getTopLeft(rule).dx,
        tester.getTopLeft(find.text('第二项')).dx,
      );
    },
  );

  testWidgets(
    'expansion reverses in flight, respects reduced motion and keeps the title action independent',
    (tester) async {
      var expanded = true, reduce = false;
      var edits = 0;
      Future<void> pump() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(disableAnimations: reduce),
              child: SfListSection.expandable(
                title: '我的账本',
                expanded: expanded,
                onExpandedChanged: (next) => expanded = next,
                trailing: TextButton(
                  onPressed: () => edits++,
                  child: const Text('编辑'),
                ),
                children: const [
                  SfListItem(title: '账本一'),
                  SfListItem(title: '账本二'),
                ],
              ),
            ),
          ),
        ),
      );
      await pump();
      await tester.tap(find.text('编辑'));
      expect(edits, 1);
      expect(expanded, isTrue);
      final section = find.byType(SfListSection);
      final full = tester.getSize(section).height;
      await tester.tap(find.text('我的账本'));
      await pump();
      await tester.pump(const Duration(milliseconds: 90));
      final partial = tester.getSize(section).height;
      expect(partial, lessThan(full));
      await tester.tap(find.text('我的账本'));
      await pump();
      expect(tester.getSize(section).height, closeTo(partial, .01));
      await tester.pumpAndSettle();
      expect(tester.getSize(section).height, full);
      expanded = false;
      reduce = true;
      await pump();
      expect(find.text('账本一'), findsNothing);
      expect(tester.getSize(section).height, lessThan(partial));
    },
  );
}
