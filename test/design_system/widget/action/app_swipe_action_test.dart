import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/widget/action/app_action_tone.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';

void main() {
  testWidgets('cancel beyond the threshold never triggers a swipe action', (
    tester,
  ) async {
    var actions = 0;
    Future<void> pump(bool reduceMotion) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: reduceMotion),
            child: SizedBox(
              width: 400,
              child: AppSwipeAction(
                key: const ValueKey('row'),
                primaryAction: AppSwipeActionItem(
                  label: '编辑',
                  icon: Icons.edit,
                  onTriggered: () => actions++,
                ),
                child: const SizedBox(height: 60, child: Text('记录')),
              ),
            ),
          ),
        ),
      ),
    );

    await pump(false);
    final row = find.text('记录');
    final origin = tester.getTopLeft(row);
    final drag = await tester.startGesture(tester.getCenter(row));
    await drag.moveBy(const Offset(180, 0));
    await tester.pump();
    expect(tester.getTopLeft(row).dx, origin.dx + 180);
    await drag.cancel();
    await tester.pump();
    expect(actions, 0);
    await tester.pump(AppMotion.durationStandard ~/ 2);
    expect(
      tester.getTopLeft(row).dx,
      inExclusiveRange(origin.dx, origin.dx + 180),
    );
    await pump(true);
    expect(tester.getTopLeft(row), origin);

    final next = await tester.startGesture(tester.getCenter(row));
    await next.moveBy(const Offset(180, 0));
    await tester.pump();
    expect(tester.getTopLeft(row).dx, origin.dx + 180);
    await next.up();
    await tester.pump();
    expect(tester.getTopLeft(row), origin);
    expect(actions, 1);
  });

  testWidgets('action background is hidden until the row is dragged', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: AppSwipeAction(
              key: const ValueKey('row'),
              primaryAction: AppSwipeActionItem(
                label: '编辑',
                icon: Icons.edit,
                onTriggered: () {},
              ),
              child: const SizedBox(height: 60, child: Text('交易记录')),
            ),
          ),
        ),
      ),
    );

    const backgroundKey = ValueKey('app-swipe-action-background');
    expect(tester.getSize(find.byKey(backgroundKey)).width, 0);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('交易记录')),
    );
    await gesture.moveBy(const Offset(120, 0));
    await tester.pump();

    expect(tester.getSize(find.byKey(backgroundKey)).width, 120);
    await gesture.up();
  });

  testWidgets('action content fits while the background is being revealed', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: AppSwipeAction(
              key: const ValueKey('row'),
              primaryAction: AppSwipeActionItem(
                label: '编辑',
                icon: Icons.edit,
                onTriggered: () {},
              ),
              child: const SizedBox(height: 60, child: Text('交易记录')),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('交易记录')),
    );
    await gesture.moveBy(const Offset(80, 0));
    await tester.pump();

    expect(tester.takeException(), isNull);
    await gesture.up();
  });

  testWidgets('right swipe selects primary then secondary action by distance', (
    tester,
  ) async {
    var editCount = 0;
    var deleteCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: AppSwipeAction(
              key: const ValueKey('row'),
              primaryAction: AppSwipeActionItem(
                label: '编辑',
                icon: Icons.edit,
                onTriggered: () => editCount++,
              ),
              secondaryAction: AppSwipeActionItem(
                label: '删除',
                icon: Icons.delete,
                onTriggered: () => deleteCount++,
                tone: AppActionTone.danger,
              ),
              child: const SizedBox(height: 60, child: Text('还款记录')),
            ),
          ),
        ),
      ),
    );

    final row = find.text('还款记录');
    await tester.drag(row, const Offset(99, 0));
    await tester.pumpAndSettle();
    expect(editCount, 0);
    expect(deleteCount, 0);

    final drag = await tester.startGesture(tester.getCenter(row));
    await drag.moveBy(const Offset(220, 0));
    await tester.pump();
    expect(find.text('删除'), findsOneWidget);
    await drag.moveBy(const Offset(-120, 0));
    await tester.pump();
    expect(find.text('编辑'), findsOneWidget);
    await drag.up();
    await tester.pumpAndSettle();
    expect(editCount, 1);
    expect(deleteCount, 0);

    final next = await tester.startGesture(tester.getCenter(row));
    await next.moveBy(const Offset(220, 0));
    await tester.pump();
    expect(find.text('删除'), findsOneWidget);
    await next.up();
    await tester.pump();
    await tester.pump(AppMotion.durationStandard ~/ 2);
    expect(find.text('删除'), findsOneWidget);
    final background = find.byKey(
      const ValueKey('app-swipe-action-background'),
    );
    expect(tester.getSize(background).width, tester.getTopLeft(row).dx);
    await tester.pumpAndSettle();
    expect(editCount, 1);
    expect(deleteCount, 1);
  });

  testWidgets('left swipe does not trigger either action', (tester) async {
    var triggered = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: AppSwipeAction(
              key: const ValueKey('row'),
              primaryAction: AppSwipeActionItem(
                label: '编辑',
                icon: Icons.edit,
                onTriggered: () => triggered = true,
              ),
              secondaryAction: AppSwipeActionItem(
                label: '删除',
                icon: Icons.delete,
                onTriggered: () => triggered = true,
              ),
              child: const SizedBox(height: 60, child: Text('还款记录')),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.text('还款记录'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(triggered, isFalse);
  });

  testWidgets('single action keeps the original forty percent threshold', (
    tester,
  ) async {
    var editCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 400,
            child: AppSwipeAction(
              key: const ValueKey('row'),
              primaryAction: AppSwipeActionItem(
                label: '编辑',
                icon: Icons.edit,
                onTriggered: () => editCount++,
              ),
              child: const SizedBox(height: 60, child: Text('交易记录')),
            ),
          ),
        ),
      ),
    );

    await tester.drag(find.text('交易记录'), const Offset(159, 0));
    await tester.pumpAndSettle();
    expect(editCount, 0);

    await tester.drag(find.text('交易记录'), const Offset(160, 0));
    await tester.pumpAndSettle();
    expect(editCount, 1);
  });
}
