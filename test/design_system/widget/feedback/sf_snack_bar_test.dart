import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  Future<BuildContext> mount(WidgetTester tester, {bool reduce = false}) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduce,
            viewInsets: const EdgeInsets.only(bottom: 160),
            viewPadding: const EdgeInsets.only(top: 32),
          ),
          child: child!,
        ),
        home: const AppBottomNavigationLayoutScope(
          layout: AppBottomNavigationLayout(
            contentInset: 64,
            floatingActionInset: 64,
          ),
          child: Scaffold(body: Text('页面')),
        ),
      ),
    );
    return tester.element(find.text('页面'));
  }

  testWidgets(
    'a held notice pauses, identical content refreshes its lifetime and queued messages wait',
    (tester) async {
      final context = await mount(tester, reduce: true);
      void show() => showSfSnackBar(
        context: context,
        message: '已保存',
        duration: const Duration(seconds: 1),
      );
      show();
      await tester.pump();
      expect(tester.getBottomLeft(find.byType(SfSnackBar)).dy, lessThan(440));
      await tester.pump(const Duration(milliseconds: 800));
      show();
      await tester.pump();
      showSfSnackBar(
        context: context,
        message: '下一条',
        behavior: SfSnackBarBehavior.queue,
        position: SfSnackBarPosition.top,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('已保存'), findsOneWidget);
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('已保存')),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('下一条'), findsNothing);
      await gesture.up();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('下一条'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byType(SfSnackBar)).dy,
        inInclusiveRange(32, 65),
      );
      SfSnackBar.dismiss(context);
      await tester.pump();
      expect(find.byType(SfSnackBar), findsNothing);
    },
  );
  testWidgets('preserves an action and advances only once after tapping it', (
    tester,
  ) async {
    final context = await mount(tester);
    var taps = 0;
    showSfSnackBar(
      context: context,
      message: '已删除',
      action: SfSnackBarAction(label: '撤销', onPressed: () => taps++),
    );
    showSfSnackBar(context: context, message: '下一条');
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('下一条'), findsNothing);
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(find.text('下一条'), findsOneWidget);
    await tester.drag(find.text('下一条'), const Offset(0, 120));
    await tester.pumpAndSettle();
    expect(find.byType(SfSnackBar), findsNothing);
  });
  testWidgets(
    'same-position replacement and top to center transfer leave a single notice',
    (tester) async {
      final context = await mount(tester);
      showSfSnackBar(
        context: context,
        message: '短',
        position: SfSnackBarPosition.top,
      );
      await tester.pumpAndSettle();
      showSfSnackBar(
        context: context,
        message: '长一些的消息',
        position: SfSnackBarPosition.top,
      );
      await tester.pumpAndSettle();
      expect(find.byType(SfSnackBar), findsOneWidget);
      expect(find.text('短'), findsNothing);
      showSfSnackBar(
        context: context,
        message: '完成',
        position: SfSnackBarPosition.center,
      );
      await tester.pumpAndSettle();
      expect(find.byType(SfSnackBar), findsOneWidget);
      expect(tester.getCenter(find.text('完成')).dy, closeTo(236, 2));
    },
  );
}
