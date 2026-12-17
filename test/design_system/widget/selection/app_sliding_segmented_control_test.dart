import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/menu/app_header_select_button.dart';

void main() {
  Future<void> pumpControl(
    WidgetTester tester, {
    required int selected,
    ValueChanged<int>? onChanged,
    TextScaler? textScaler,
    bool enabled = true,
    bool reduceMotion = false,
    double? width,
    SfButtonStyle? style,
    bool header = false,
    SfSegmentOverflow overflow = SfSegmentOverflow.scroll,
    SfSegmentLayout layout = SfSegmentLayout.compact,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: textScaler, disableAnimations: reduceMotion),
          child: child!,
        ),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: SfSegmentedButton<int>(
                style: style,
                header: header,
                overflow: overflow,
                layout: layout,
                segments: const [
                  SfSegment(value: 0, label: '支出'),
                  SfSegment(value: 1, label: '收入'),
                  SfSegment(value: 2, label: '对比'),
                ],
                selected: selected,
                onChanged: enabled ? onChanged ?? (_) {} : null,
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets(
    'rapid changes settle on the latest value when motion is reduced',
    (tester) async {
      final changes = <int>[];
      final thumb = find.byKey(const ValueKey('segment-indicator'));
      await pumpControl(tester, selected: 0, onChanged: changes.add);
      final origin = tester.getCenter(thumb).dx;
      await tester.tap(find.text('收入'));
      await pumpControl(tester, selected: changes.last, onChanged: changes.add);
      await tester.pump(AppMotion.durationStandard ~/ 3);
      expect(
        tester.getCenter(thumb).dx,
        inExclusiveRange(origin, tester.getCenter(find.text('收入')).dx),
      );
      await tester.tap(find.text('对比'));
      await pumpControl(tester, selected: changes.last, onChanged: changes.add);
      await tester.pump(AppMotion.durationStandard ~/ 3);
      await pumpControl(
        tester,
        selected: changes.last,
        onChanged: changes.add,
        reduceMotion: true,
      );
      expect(tester.getCenter(thumb).dx, tester.getCenter(find.text('对比')).dx);
      await pumpControl(
        tester,
        selected: 0,
        onChanged: changes.add,
        reduceMotion: true,
      );
      expect(tester.getCenter(thumb).dx, origin);
      expect(changes, [1, 2]);
    },
  );

  testWidgets('stays compact and reports taps on every segment', (
    tester,
  ) async {
    int? tapped;
    await pumpControl(
      tester,
      selected: 0,
      onChanged: (value) => tapped = value,
    );

    expect(
      tester.getSize(find.byType(SfSegmentedButton<int>)).height,
      lessThan(40),
    );

    await tester.tap(find.text('对比'));
    expect(tapped, 2);
    await tester.tap(find.text('收入'));
    expect(tapped, 1);
  });

  testWidgets('keeps equal-width cells so the thumb aligns with labels', (
    tester,
  ) async {
    await pumpControl(tester, selected: 1);
    await tester.pumpAndSettle();

    final expenseRect = tester.getRect(find.text('支出'));
    final incomeRect = tester.getRect(find.text('收入'));
    final compareRect = tester.getRect(find.text('对比'));
    expect(
      incomeRect.left - expenseRect.left,
      moreOrLessEquals(compareRect.left - incomeRect.left, epsilon: 0.5),
    );
  });

  testWidgets('grows with accessibility text sizes without clipping', (
    tester,
  ) async {
    await pumpControl(
      tester,
      selected: 0,
      textScaler: const TextScaler.linear(2),
    );

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(SfSegmentedButton<int>)).height,
      greaterThan(40),
    );
  });

  testWidgets('supports keyboard selection', (tester) async {
    int? tapped;
    await pumpControl(
      tester,
      selected: 0,
      onChanged: (value) => tapped = value,
    );

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);

    expect(tapped, 1);
  });

  testWidgets('keeps selected semantics and disables interaction', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      int? tapped;
      await pumpControl(
        tester,
        selected: 0,
        enabled: false,
        onChanged: (value) => tapped = value,
      );

      expect(
        tester.getSemantics(find.text('支出')),
        matchesSemantics(
          label: '支出',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      await tester.tap(find.text('收入'));
      expect(tapped, isNull);
    } finally {
      semantics.dispose();
    }
  });

  testWidgets('expands five filters and keeps the full row tappable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    int? selected;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SfSegmentedButton<int>(
                style: const SfButtonStyle(
                  material: SfSurfaceFinish.translucent,
                ),
                layout: SfSegmentLayout.expanded,
                segments: const [
                  SfSegment(value: 0, label: '全部'),
                  SfSegment(value: 1, label: '调试'),
                  SfSegment(value: 2, label: '信息'),
                  SfSegment(value: 3, label: '警告'),
                  SfSegment(value: 4, label: '错误'),
                ],
                selected: 0,
                onChanged: (value) => selected = value,
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    final control = tester.getRect(find.byType(SfSegmentedButton<int>));
    expect(control.width, 280);
    final centers = [
      for (final label in ['全部', '调试', '信息', '警告', '错误'])
        tester.getCenter(find.text(label)).dx,
    ];
    for (var index = 2; index < centers.length; index++) {
      expect(
        centers[index] - centers[index - 1],
        moreOrLessEquals(centers[1] - centers[0], epsilon: 0.5),
      );
    }
    await tester.tapAt(Offset(control.right - 8, control.center.dy));
    expect(selected, 4);
  });

  testWidgets('expanded layout keeps large labels reachable by scrolling', (
    tester,
  ) async {
    int? selected;
    await pumpControl(
      tester,
      selected: 0,
      width: 150,
      textScaler: const TextScaler.linear(2),
      style: const SfButtonStyle(material: SfSurfaceFinish.translucent),
      layout: SfSegmentLayout.expanded,
      onChanged: (value) => selected = value,
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(-300, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('对比'));
    expect(selected, 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adaptive header uses the available width and text size', (
    tester,
  ) async {
    int? picked;
    await pumpControl(
      tester,
      selected: 1,
      width: 150,
      header: true,
      overflow: SfSegmentOverflow.menu,
    );
    expect(find.byType(AppHeaderSelectButton<int>), findsNothing);
    expect(find.text('支出'), findsOneWidget);

    await pumpControl(
      tester,
      selected: 1,
      width: 150,
      textScaler: const TextScaler.linear(2),
      header: true,
      overflow: SfSegmentOverflow.menu,
      onChanged: (value) => picked = value,
    );
    expect(find.byType(AppHeaderSelectButton<int>), findsOneWidget);
    expect(find.text('支出'), findsNothing);
    await tester.tap(find.byType(AppHeaderSelectButton<int>));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.text('收入').last),
      isSemantics(isSelected: true),
    );
    await tester.tap(find.text('对比'));
    await tester.pumpAndSettle();
    expect(picked, 2);
    expect(find.byType(MenuItemButton), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled adaptive dropdown does not open', (tester) async {
    await pumpControl(
      tester,
      selected: 1,
      width: 90,
      enabled: false,
      header: true,
      overflow: SfSegmentOverflow.menu,
    );
    expect(find.byType(AppHeaderSelectButton<int>), findsOneWidget);
    expect(
      tester.getSemantics(find.text('收入')),
      isSemantics(isSelected: true, isEnabled: false, hasTapAction: false),
    );
    await tester.tap(find.byType(AppHeaderSelectButton<int>));
    await tester.pumpAndSettle();
    expect(find.byType(MenuItemButton), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
