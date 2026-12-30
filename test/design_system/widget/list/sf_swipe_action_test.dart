import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/design_system.dart';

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
              child: SfSwipeAction(
                key: const ValueKey('row'),
                startActions: [
                  SfSwipeActionItem(
                    label: '编辑',
                    icon: Icons.edit,
                    onTriggered: () => actions++,
                  ),
                ],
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
            child: SfSwipeAction(
              key: const ValueKey('row'),
              startActions: [
                SfSwipeActionItem(
                  label: '编辑',
                  icon: Icons.edit,
                  onTriggered: () {},
                ),
              ],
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
            child: SfSwipeAction(
              key: const ValueKey('row'),
              startActions: [
                SfSwipeActionItem(
                  label: '编辑',
                  icon: Icons.edit,
                  onTriggered: () {},
                ),
              ],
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
            child: SfSwipeAction(
              key: const ValueKey('row'),
              startActions: [
                SfSwipeActionItem(
                  label: '编辑',
                  icon: Icons.edit,
                  onTriggered: () => editCount++,
                ),
                SfSwipeActionItem(
                  label: '删除',
                  icon: Icons.delete,
                  onTriggered: () => deleteCount++,
                  tone: SfActionTone.danger,
                ),
              ],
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
    await tester.pumpAndSettle();
    expect(find.text('删除'), findsNothing);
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
            child: SfSwipeAction(
              key: const ValueKey('row'),
              startActions: [
                SfSwipeActionItem(
                  label: '编辑',
                  icon: Icons.edit,
                  onTriggered: () => triggered = true,
                ),
                SfSwipeActionItem(
                  label: '删除',
                  icon: Icons.delete,
                  onTriggered: () => triggered = true,
                ),
              ],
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
            child: SfSwipeAction(
              key: const ValueKey('row'),
              startActions: [
                SfSwipeActionItem(
                  label: '编辑',
                  icon: Icons.edit,
                  onTriggered: () => editCount++,
                ),
              ],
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
  testWidgets(
    'reveal exposes each side and closes on tap, reversal or outside press',
    (tester) async {
      final calls = <String>[];
      SfSwipeActionItem action(String label) => SfSwipeActionItem(
        label: label,
        icon: Icons.info,
        onTriggered: () => calls.add(label),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: SfSwipeAction(
                mode: SfSwipeActionMode.reveal,
                startActions: [action('编辑'), action('复制')],
                endActions: [action('删除')],
                child: SfListItem(title: '记录', onTap: () => calls.add('打开')),
              ),
            ),
          ),
        ),
      );
      final row = find.byType(SfListItem);
      final origin = tester.getTopLeft(row);
      Future<void> slide(double x) async {
        await tester.dragFrom(const Offset(190, 28), Offset(x, 0));
        await tester.pumpAndSettle();
      }

      await slide(125);
      expect(calls, isEmpty);
      expect(tester.getTopLeft(row).dx, greaterThan(origin.dx));
      await tester.tap(find.text('复制'));
      await tester.pumpAndSettle();
      expect(calls, ['复制']);
      expect(tester.getTopLeft(row), origin);
      await slide(-75);
      expect(tester.getTopLeft(row).dx, lessThan(origin.dx));
      await tester.tapAt(const Offset(40, 160));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row), origin);
      await slide(-75);
      await slide(70);
      expect(tester.getTopLeft(row), origin);
      await slide(-75);
      await tester.tap(find.text('删除'));
      await tester.pumpAndSettle();
      expect(calls, ['复制', '删除']);
    },
  );

  testWidgets(
    'disabling during a drag cancels pending actions and preserves child state',
    (tester) async {
      var calls = 0;
      Future<void> pump(bool enabled) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: SfSwipeAction(
                enabled: enabled,
                endActions: [
                  SfSwipeActionItem(
                    label: '编辑',
                    icon: Icons.edit,
                    onTriggered: () => calls++,
                  ),
                ],
                child: const SfListItem(title: '记录'),
              ),
            ),
          ),
        ),
      );
      await pump(true);
      final row = find.byType(SfListItem);
      final initial = tester.element(row);
      final drag = await tester.startGesture(tester.getCenter(row));
      await drag.moveBy(const Offset(-146, 0));
      await tester.pump();
      expect(tester.getTopLeft(row).dx, lessThan(0));
      await pump(false);
      await drag.up();
      await tester.pumpAndSettle();
      expect(tester.element(row), same(initial));
      expect(tester.getTopLeft(row).dx, 0);
      expect(calls, 0);
    },
  );
}
