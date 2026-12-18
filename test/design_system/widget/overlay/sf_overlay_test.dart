import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/surface/surface_material/sf_surface_material.dart';

void main() {
  Future<BuildContext> host(
    WidgetTester tester, {
    bool reduce = false,
    double scale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 760);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            disableAnimations: reduce,
            textScaler: TextScaler.linear(scale),
          ),
          child: child!,
        ),
        home: const Scaffold(body: Text('页面')),
      ),
    );
    return tester.element(find.text('页面'));
  }

  final surface = find.byType(SfSurfaceLayer).first;

  testWidgets(
    'auto uses window size, ignores the keyboard for placement and keeps actions visible',
    (tester) async {
      final context = await host(tester);
      final result = showSfConfirmDialog(
        context: context,
        title: '保存修改？',
        description: '说明' * 300,
      );
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(surface).dy, 744);
      expect(
        tester.getCenter(find.text('取消')).dy,
        tester.getCenter(find.text('确定')).dy,
      );
      tester.view.viewInsets = const FakeViewPadding(bottom: 430);
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(surface).dy, 314);
      expect(find.text('确定').hitTestable(), findsOneWidget);
      tester.view.resetViewInsets();
      tester.view.physicalSize = const Size(600, 900);
      await tester.pumpAndSettle();
      expect(tester.getCenter(surface), const Offset(300, 450));
      tester.view.physicalSize = const Size(560, 320);
      await tester.pumpAndSettle();
      expect(tester.getCenter(surface), const Offset(280, 160));
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(await result, isTrue);
    },
  );

  testWidgets(
    'barrier and system back dismiss independently, including mid-transition',
    (tester) async {
      final context = await host(tester);
      final result = showSfConfirmDialog(
        context: context,
        title: '确认',
        backDismissible: false,
      );
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(SfDialog), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
      final next = showSfConfirmDialog(
        context: context,
        title: '确认',
        barrierDismissible: false,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tapAt(const Offset(10, 10));
      await tester.pump();
      expect(
        ModalRoute.of(tester.element(find.byType(SfDialog)))!.isCurrent,
        isTrue,
      );
      final before = tester.getCenter(surface);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(tester.getCenter(surface), before);
      await tester.pumpAndSettle();
      expect(await next, isFalse);
    },
  );

  testWidgets(
    'input keeps invalid text and returns the original value on keyboard submit',
    (tester) async {
      final context = await host(tester);
      final result = showSfInputDialog(
        context: context,
        title: '重命名',
        initialValue: '旧名称',
        validator: (v) => v == '旧名称' ? '请修改名称' : null,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(find.text('请修改名称'), findsOneWidget);
      expect(find.text('旧名称'), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' 新名称 ');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(await result, ' 新名称 ');
    },
  );

  testWidgets(
    'long actions stack, custom placement and reduced motion apply immediately',
    (tester) async {
      final context = await host(tester, reduce: true, scale: 1.6);
      final result = showSfConfirmDialog(
        context: context,
        title: '保存修改？',
        confirmLabel: '保存修改并继续操作',
        alignment: SfDialogAlignment.center,
        style: const SfDialogStyle(material: SfSurfaceFinish.soft),
      );
      await tester.pump();
      expect(tester.getCenter(surface), const Offset(180, 380));
      expect(
        tester.widget<SfSurfaceLayer>(surface).material,
        SfSurfaceFinish.soft,
      );
      expect(
        tester.getCenter(find.text('保存修改并继续操作')).dy,
        lessThan(tester.getCenter(find.text('取消')).dy),
      );
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(await result, isFalse);
    },
  );

  testWidgets(
    'action sheet skips disabled items and returns the selected value once',
    (tester) async {
      final context = await host(tester);
      final result = showSfBottomSheet<int>(
        context: context,
        builder: (_) => const SfBottomSheet<int>.actions(
          title: '选择操作',
          items: [
            SfSheetAction(value: 1, label: '分享', enabled: false),
            SfSheetAction(value: 2, label: '删除', tone: SfActionTone.danger),
          ],
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('分享'));
      await tester.pumpAndSettle();
      expect(find.text('取消'), findsOneWidget);
      await tester.tap(find.text('删除'));
      await tester.pumpAndSettle();
      expect(await result, 2);
    },
  );

  testWidgets(
    'dragging the list expands the sheet and keeps the footer visible',
    (tester) async {
      final context = await host(tester);
      showSfBottomSheet<void>(
        context: context,
        builder: (_) => SfBottomSheet(
          expandable: true,
          heightFactor: .5,
          title: '选择项目',
          footer: const Text('底部操作'),
          child: ListView.builder(
            primary: true,
            itemCount: 100,
            itemBuilder: (_, i) => ListTile(title: Text('项目 $i')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getSize(surface).height, 380);
      await tester.drag(find.byType(ListView), const Offset(0, -360));
      await tester.pumpAndSettle();
      expect(tester.getSize(surface).height, 760);
      expect(find.text('底部操作').hitTestable(), findsOneWidget);
      await tester.dragFrom(const Offset(180, 14), const Offset(0, 320));
      await tester.pumpAndSettle();
      expect(tester.getSize(surface).height, 380);
      await tester.dragFrom(const Offset(180, 394), const Offset(0, -320));
      await tester.pumpAndSettle();
      expect(tester.getSize(surface).height, 760);
    },
  );
}
