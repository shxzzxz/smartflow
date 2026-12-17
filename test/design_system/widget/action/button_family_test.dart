import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/surface/surface_material/sf_surface_material.dart'
    show SfSurfaceLayer;

void main() {
  testWidgets(
    'transparent material keeps its light when blur is off and honors high contrast',
    (tester) async {
      Future<void> pump({bool blur = true, bool highContrast = false}) =>
          tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.light(),
              home: Scaffold(
                body: MediaQuery(
                  data: MediaQueryData(highContrast: highContrast),
                  child: SfButton(
                    label: '更新',
                    description: '约需 2 分钟',
                    style: SfButtonStyle.transparent(materialBackdrop: blur),
                    onPressed: () {},
                  ),
                ),
              ),
            ),
          );
      await pump();
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(
        tester.getSemantics(find.byType(FilledButton)).label,
        contains('约需 2 分钟'),
      );
      await pump(blur: false);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester.widget<SfSurfaceLayer>(find.byType(SfSurfaceLayer)).material,
        SfSurfaceFinish.glass,
      );
      await pump(highContrast: true);
      expect(find.byType(BackdropFilter), findsNothing);
      expect(
        tester
            .widget<FilledButton>(find.byType(FilledButton))
            .style!
            .backgroundColor!
            .resolve({})!
            .a,
        1,
      );
    },
  );

  testWidgets(
    'floating actions follow the pointer and reset on cancellation or reduced motion',
    (tester) async {
      var taps = 0;
      Future<void> pump({bool reduced = false}) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(
                child: SfFloatingActionButton(
                  icon: const Icon(Icons.add),
                  label: '操作',
                  onPressed: () => taps++,
                ),
              ),
            ),
          ),
        ),
      );
      await pump();
      final target = find.byType(FilledButton);
      final atRest = tester.getTopLeft(target);
      await tester.tap(target);
      expect(taps, 1);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(tester.getTopLeft(target).dx, greaterThan(atRest.dx));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(target), atRest);
      final start = tester.getCenter(target);
      final gesture = await tester.startGesture(start);
      await tester.pump();
      await gesture.moveBy(const Offset(22, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(tester.getCenter(target).dx, greaterThan(start.dx));
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(target), atRest);
      expect(taps, 1);
      await pump(reduced: true);
      final down = await tester.startGesture(start);
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.getTopLeft(target), atRest);
      await down.up();
      expect(taps, 2);
    },
  );

  testWidgets('press scale can be disabled without blocking the action', (
    tester,
  ) async {
    var taps = 0;
    Future<void> pump(bool enabled) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SfButton(
              label: '保存',
              pressScaleEnabled: enabled,
              onPressed: () => taps++,
            ),
          ),
        ),
      ),
    );
    final target = find.byType(FilledButton);
    for (final enabled in [true, false]) {
      await pump(enabled);
      final origin = tester.getTopLeft(target);
      final gesture = await tester.startGesture(tester.getCenter(target));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(
        tester.getTopLeft(target).dx,
        enabled ? greaterThan(origin.dx) : equals(origin.dx),
      );
      await gesture.up();
      await tester.pumpAndSettle();
    }
    expect(taps, 2);
  });

  testWidgets(
    'local button overrides inherit the global preset and respect instance constraints',
    (tester) async {
      final theme = AppTheme.light();
      await tester.pumpWidget(
        MaterialApp(
          theme: theme.copyWith(
            extensions: [
              ...theme.extensions.values,
              const SfButtonThemes(
                buttonTheme: SfButtonThemeData(
                  tonalStyle: SfButtonStyle(
                    colors: SfButtonDefaults.danger,
                    cornerRadius: 28,
                  ),
                ),
              ),
            ],
          ),
          home: Scaffold(
            body: SfButtonTheme.merge(
              data: const SfButtonThemeData(
                style: SfButtonStyle(cornerRadius: 8),
              ),
              child: SfButton(
                label: '撤销',
                onPressed: () {},
                style: const SfButtonStyle.tonal(
                  constraints: BoxConstraints.tightFor(width: 126),
                ),
              ),
            ),
          ),
        ),
      );
      final button = find.byType(FilledButton);
      final style = tester.widget<FilledButton>(button).style!;
      expect(tester.getSize(button).width, 126);
      expect(
        style.backgroundColor!.resolve({}),
        theme.colorScheme.errorContainer,
      );
      expect(
        (style.shape!.resolve({}) as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(8),
      );
    },
  );

  testWidgets('a hidden floating action cannot receive taps or be announced', (
    tester,
  ) async {
    var taps = 0;
    Future<void> pump(bool visible, bool extended) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SfFloatingActionButton(
            icon: const Icon(Icons.add),
            label: '记一笔',
            visible: visible,
            extended: extended,
            onPressed: () => taps++,
          ),
        ),
      ),
    );
    await pump(true, false);
    final icon = find.byIcon(Icons.add);
    final initialWidth = tester.getSize(find.byType(FilledButton)).width;
    await tester.tap(icon);
    await pump(true, true);
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(FilledButton)).width,
      greaterThan(initialWidth),
    );
    final point = tester.getCenter(icon);
    await pump(false, true);
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(find.bySemanticsLabel('记一笔'), findsNothing);
  });

  testWidgets(
    'selected icon supports long press and locks both actions while loading',
    (tester) async {
      var taps = 0;
      Future<void> pump(bool loading) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SfIconButton(
              tooltip: '收藏',
              icon: const Icon(Icons.star_outline),
              selectedIcon: const Icon(Icons.star),
              selected: true,
              loading: loading,
              onPressed: () => taps++,
              onLongPress: () => taps += 10,
            ),
          ),
        ),
      );
      await pump(false);
      await tester.longPress(find.byIcon(Icons.star));
      await pump(true);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byType(SfIconButton));
      await tester.longPress(find.byType(SfIconButton));
      expect(taps, 10);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    },
  );

  testWidgets('a wide indicator can reach the shortest item at either end', (
    tester,
  ) async {
    final changes = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SfSegmentedButton<int>(
            layout: SfSegmentLayout.intrinsic,
            segments: const [
              SfSegment(value: 0, label: '周'),
              SfSegment(value: 1, label: '按自定义日期查看'),
              SfSegment(value: 2, label: '月'),
            ],
            selected: 1,
            onChanged: changes.add,
          ),
        ),
      ),
    );
    final start = tester.getCenter(find.text('按自定义日期查看'));
    for (final label in ['周', '月']) {
      await tester.dragFrom(start, tester.getCenter(find.text(label)) - start);
      await tester.pumpAndSettle();
    }
    expect(changes, [0, 2]);
  });

  testWidgets(
    'drag selects once on release and skips cancelled and disabled targets in RTL',
    (tester) async {
      final changes = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: SfSegmentedButton<int>(
                layout: SfSegmentLayout.intrinsic,
                segments: const [
                  SfSegment(value: 0, label: '周'),
                  SfSegment(value: 1, label: '季度', enabled: false),
                  SfSegment(value: 2, label: '自定义'),
                ],
                selected: 0,
                onChanged: changes.add,
              ),
            ),
          ),
        ),
      );
      final start = tester.getCenter(find.text('周'));
      final end = tester.getCenter(find.text('自定义'));
      final gesture = await tester.startGesture(start);
      await gesture.moveTo(end);
      await tester.pump();
      expect(changes, isEmpty);
      await gesture.cancel();
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      await tester.dragFrom(start, tester.getCenter(find.text('季度')) - start);
      await tester.pumpAndSettle();
      expect(changes, isEmpty);
      await tester.dragFrom(start, end - start);
      await tester.pumpAndSettle();
      expect(changes, [2]);
      expect(
        tester.getCenter(find.byKey(const ValueKey('segment-indicator'))).dx,
        closeTo(start.dx, .01),
      );
    },
  );
}
