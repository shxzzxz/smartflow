import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/settings/app_settings_row.dart';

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
                      ? AppPlainSwitchRow(
                          label: '显示余额',
                          value: value,
                          onChanged: onChanged,
                        )
                      : AppSettingsSwitchRow(
                          label: '显示余额',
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
        await tester.tap(find.byType(Switch));
        await pump(true, null);
        await tester.tap(find.text('显示余额'), warnIfMissed: false);
        await tester.tap(find.byType(Switch), warnIfMissed: false);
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
          body: AppSettingsRow(
            label: '显示余额',
            description: '在账户列表中显示余额',
            onTap: () => taps++,
            child: const Text('开启'),
          ),
        ),
      ),
    );

    expect(find.text('显示余额'), findsOneWidget);
    expect(find.text('在账户列表中显示余额'), findsOneWidget);
    expect(find.text('开启'), findsOneWidget);
    expect(
      tester.getSize(find.byType(AppSettingsRow)).height,
      AppComponentTokens.controlMinHeight,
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
          body: AppSettingsSwitchRow(
            label: '显示余额',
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
          body: AppSettingsSelectRow<int>(
            label: '下拉灵敏度',
            description: '调整首页下拉多远后松开即可新增交易',
            value: selected,
            options: const [
              AppSelectOption(value: 0, label: '灵敏'),
              AppSelectOption(value: 1, label: '标准'),
              AppSelectOption(value: 2, label: '稳妥'),
            ],
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.text('下拉灵敏度'), findsOneWidget);
    expect(find.text('灵敏'), findsOneWidget);
    expect(find.byIcon(RemixIcons.arrow_right_s_line), findsOneWidget);

    await tester.tap(find.text('下拉灵敏度'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('稳妥'));

    expect(selected, 2);
  });

  testWidgets('settings select row keeps a 48dp target without description', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: AppSettingsSelectRow<int>(
            label: '主题',
            value: 0,
            options: const [AppSelectOption(value: 0, label: '跟随系统')],
            onChanged: (_) {},
          ),
        ),
      ),
    );

    expect(
      tester.getSize(find.byType(AppSettingsSelectRow<int>)).height,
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
                  AppSettingsSwitchRow(
                    label: '导航栏文字',
                    description: description,
                    value: true,
                    onChanged: (_) {},
                  ),
                  AppSettingsSelectRow<int>(
                    label: '下拉灵敏度',
                    description: description,
                    value: 0,
                    options: const [AppSelectOption(value: 0, label: '标准')],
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
          .getSize(find.byType(AppSettingsSwitchRow))
          .height;
      final selectHeight = tester
          .getSize(find.byType(AppSettingsSelectRow<int>))
          .height;

      expect(switchHeight, AppComponentTokens.controlMinHeight);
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
              child: AppSettingsSelectRow<int>(
                label: '下拉灵敏度',
                value: 0,
                options: const [
                  AppSelectOption(value: 0, label: '灵敏'),
                  AppSelectOption(value: 1, label: '标准'),
                  AppSelectOption(value: 2, label: '稳妥'),
                ],
                onChanged: (_) {},
              ),
            ),
          ),
        ),
      ),
    );

    final trigger = tester.getRect(find.byType(AppSettingsSelectRow<int>));
    await tester.tap(find.text('下拉灵敏度'));
    await tester.pumpAndSettle();

    final itemFinder = find.byWidgetPredicate(
      (widget) => widget is PopupMenuItem<int>,
    );
    final firstItem = tester.getRect(itemFinder.first);
    final lastItem = tester.getRect(itemFinder.last);
    expect(firstItem.right, closeTo(trigger.right, 1));
    expect(lastItem.bottom, lessThanOrEqualTo(trigger.top));
  });
}
