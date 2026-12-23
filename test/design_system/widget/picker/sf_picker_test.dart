import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/widget/overlay/overlay_surface.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';

void main() {
  testWidgets('single wheel takes the available width', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(
          body: SfPicker<int>.single(
            options: [SfPickerOption(value: 1, label: '一')],
            value: 1,
            onChanged: null,
          ),
        ),
      ),
    );

    expect(find.byType(ListWheelScrollView), findsOneWidget);
    expect(
      tester
          .widget<ListWheelScrollView>(find.byType(ListWheelScrollView))
          .physics,
      isA<NeverScrollableScrollPhysics>(),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('number wheel previews each valid value and settles once', (
    tester,
  ) async {
    final changed = <int>[];
    final settled = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfPicker<int>.number(
            value: 3,
            min: 1,
            max: 10,
            onChanged: changed.add,
            onChangeEnd: settled.add,
          ),
        ),
      ),
    );

    final wheel = find.byType(ListWheelScrollView);
    final gesture = await tester.startGesture(tester.getCenter(wheel));
    await gesture.moveBy(const Offset(0, -12));
    await tester.pump();
    await gesture.moveBy(const Offset(0, -88));
    await tester.pump();
    expect(changed, isNotEmpty);
    expect(settled, isEmpty);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(settled, [changed.last]);
  });

  testWidgets('number wheel wraps when wrapAround is enabled', (tester) async {
    final changed = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfPicker<int>.number(
            value: 2,
            min: 0,
            max: 2,
            wrapAround: true,
            onChanged: changed.add,
          ),
        ),
      ),
    );

    _wheelController(tester, 0).jumpToItem(3);
    await tester.pumpAndSettle();

    expect(changed, [0]);
    expect(_wheelController(tester, 0).selectedItem, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('disabled row snaps to the nearest available value on release', (
    tester,
  ) async {
    final settled = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfPicker<int>.single(
            options: const [
              SfPickerOption(value: 0, label: '甲'),
              SfPickerOption(value: 1, label: '乙'),
              SfPickerOption(value: 2, label: '丙'),
              SfPickerOption(value: 3, label: '丁', enabled: false),
              SfPickerOption(value: 4, label: '戊'),
            ],
            value: 0,
            onChanged: null,
            onChangeEnd: settled.add,
          ),
        ),
      ),
    );

    final wheel = _wheelController(tester, 0);
    wheel.jumpToItem(3);
    await tester.pumpAndSettle();
    expect(wheel.selectedItem, 2);
    expect(settled, [2]);
  });

  testWidgets('date wheel restores the preferred day after a short month', (
    tester,
  ) async {
    var date = DateTime(2025, 1, 31);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => SfDatePicker.single(
              initialValue: date,
              granularity: SfDatePickerGranularity.date,
              presentation: SfDatePickerPresentation.wheel,
              onSelected: (value) => setState(() => date = value),
            ),
          ),
        ),
      ),
    );

    _wheelController(tester, 1).jumpToItem(1);
    await tester.pumpAndSettle();
    expect(date, DateTime(2025, 2, 28));
    expect(_wheelController(tester, 2).selectedItem, 27);
    _wheelController(tester, 1).jumpToItem(2);
    await tester.pumpAndSettle();
    expect(date, DateTime(2025, 3, 31));
    expect(_wheelController(tester, 2).selectedItem, 30);
  });

  testWidgets('minute wheel wraps without advancing the hour', (tester) async {
    SfTimeValue? time;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfTimePicker(
            value: const SfTimeValue(hour: 15, minute: 59),
            onChanged: (value) => time = value,
          ),
        ),
      ),
    );

    final minutes = _wheelController(tester, 1);
    minutes.jumpToItem(60);
    await tester.pumpAndSettle();
    expect(time?.hour, 15);
    expect(time?.minute, 0);
    expect(minutes.selectedItem, 60);
  });

  testWidgets(
    'changing only the date preserves the original time and precision',
    (tester) async {
      final initial = DateTime.utc(2026, 5, 20, 13, 12, 34, 567, 891);
      DateTime? result;
      await _openDateTime(tester, initial, (value) => result = value);
      expect(find.byType(SfTimePicker), findsOneWidget);
      await tester.tap(find.text('21'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(result, DateTime.utc(2026, 5, 21, 13, 12, 34, 567, 891));
      expect(result!.isUtc, isTrue);
    },
  );

  testWidgets('compact dialog keeps both drafts and discards edits on cancel', (
    tester,
  ) async {
    final initial = DateTime(2026, 5, 20, 13, 12);
    var result = initial;
    await _openDateTime(
      tester,
      initial,
      (value) => result = value ?? initial,
      size: const Size(360, 520),
      scale: 1.5,
    );

    expect(find.byType(SfTimePicker), findsNothing);
    await tester.tap(find.text('21'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('时间'));
    await tester.pumpAndSettle();
    _wheelController(tester, 0).jumpToItem(15);
    await tester.pumpAndSettle();
    await tester.tap(find.text('日期'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('时间'));
    await tester.pumpAndSettle();
    expect(_wheelController(tester, 0).selectedItem, 15);
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(result, DateTime(2026, 5, 21, 15, 12));

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('22'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(result, initial);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single cascader restores the selected descendant path', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfCascader<String>.single(
            options: const [
              SfPickerOption(
                value: 'parent',
                label: '父级',
                children: [SfPickerOption(value: 'child', label: '子级')],
              ),
            ],
            value: 'child',
            onSelected: (_) {},
          ),
        ),
      ),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-0')),
        matching: find.text('父级'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-1')),
        matching: find.text('子级'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('single cascader returns the complete stable value path', (
    tester,
  ) async {
    List<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfCascader<String>.single(
            options: const [
              SfPickerOption(
                value: 'province',
                label: '省',
                children: [
                  SfPickerOption(
                    value: 'city',
                    label: '市',
                    children: [SfPickerOption(value: 'district', label: '区')],
                  ),
                ],
              ),
            ],
            onSelected: (path) => result = path,
          ),
        ),
      ),
    );

    await tester.tap(find.text('省'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('市'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('区'));
    await tester.pumpAndSettle();

    expect(result, ['province', 'city', 'district']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('cascader rebuilds a path by stable values within each parent', (
    tester,
  ) async {
    Widget host(List<SfPickerOption<String>> options) => MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: SfCascader<String>.single(options: options, onSelected: (_) {}),
      ),
    );
    await tester.pumpWidget(
      host([
        const SfPickerOption(
          value: 'a',
          label: '甲',
          children: [
            SfPickerOption(
              value: 'shared',
              label: '甲共享',
              children: [SfPickerOption(value: 'leaf-a', label: '甲叶')],
            ),
          ],
        ),
        const SfPickerOption(
          value: 'b',
          label: '乙',
          children: [
            SfPickerOption(
              value: 'shared',
              label: '乙共享',
              children: [SfPickerOption(value: 'leaf-b', label: '乙叶')],
            ),
          ],
        ),
      ]),
    );
    await tester.tap(find.text('乙'));
    await tester.pump();
    await tester.tap(find.text('乙共享'));
    await tester.pump();

    await tester.pumpWidget(
      host([
        const SfPickerOption(
          value: 'a',
          label: '甲新',
          children: [
            SfPickerOption(
              value: 'shared',
              label: '甲共享新',
              children: [SfPickerOption(value: 'leaf-a', label: '甲叶新')],
            ),
          ],
        ),
        const SfPickerOption(
          value: 'b',
          label: '乙新',
          children: [
            SfPickerOption(
              value: 'shared',
              label: '乙共享新',
              children: [SfPickerOption(value: 'leaf-b', label: '乙叶新')],
            ),
          ],
        ),
      ]),
    );

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-1')),
        matching: find.text('乙共享新'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-2')),
        matching: find.text('乙叶新'),
      ),
      findsOneWidget,
    );
    expect(find.text('甲共享新'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('single cascader sheet returns the selected scalar value', (
    tester,
  ) async {
    String? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showSfSingleCascaderSheet<String>(
                  context: context,
                  layout: SfCascaderLayout.tabs,
                  options: const [
                    SfPickerOption(
                      value: 'parent',
                      label: '父级',
                      children: [SfPickerOption(value: 'child', label: '子级')],
                    ),
                  ],
                );
              },
              child: const Text('打开级联'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开级联'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('父级'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('子级'));
    await tester.pumpAndSettle();

    expect(result, 'child');
  });

  testWidgets(
    'renders a linked multi-column picker and updates lower options',
    (tester) async {
      var values = <int?>[1, 11];
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SfPicker<int>.linked(
              columnCount: 2,
              selectedValues: values,
              optionsBuilder: (selected, column) => column == 0
                  ? const [
                      SfPickerOption(value: 1, label: '甲'),
                      SfPickerOption(value: 2, label: '乙'),
                    ]
                  : selected.first == 1
                  ? const [SfPickerOption(value: 11, label: '甲一')]
                  : const [SfPickerOption(value: 21, label: '乙一')],
              onChanged: (next) => values = next,
            ),
          ),
        ),
      );

      expect(find.text('甲一'), findsOneWidget);
      expect(find.byType(ListWheelScrollView), findsNWidgets(2));
      final parentWheel = tester.widget<ListWheelScrollView>(
        find.byType(ListWheelScrollView).first,
      );
      (parentWheel.controller! as FixedExtentScrollController).jumpToItem(1);
      await tester.pumpAndSettle();

      expect(values, [2, 21]);
      expect(find.text('乙一'), findsOneWidget);
      expect(find.text('甲一'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('supports 12-hour time with seconds precision', (tester) async {
    SfTimeValue? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfTimePicker(
            value: const SfTimeValue(hour: 13, minute: 25, second: 40),
            use24HourFormat: false,
            precision: SfTimePickerPrecision.second,
            onChanged: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.text('下午'), findsOneWidget);
    expect(find.byType(ListWheelScrollView), findsNWidgets(4));
    expect(tester.takeException(), isNull);
    expect(selected, isNull);
  });

  testWidgets('calendar reflects an external date update in the same widget', (
    tester,
  ) async {
    var value = DateTime(2026, 5, 20);
    late StateSetter update;
    final edits = <DateTime>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              update = setState;
              return SfDatePicker.single(
                granularity: SfDatePickerGranularity.date,
                initialValue: value,
                onSelected: edits.add,
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('2026年5月'), findsOneWidget);
    update(() => value = DateTime(2027, 1, 5));
    await tester.pumpAndSettle();
    expect(find.text('2027年1月'), findsOneWidget);
    expect(edits, isEmpty);
    await tester.tap(find.text('6'));
    expect(edits, [DateTime(2027, 1, 6)]);
  });

  testWidgets('calendar shows adjacent month dates and selects them', (
    tester,
  ) async {
    DateTime? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfDatePicker.single(
            granularity: SfDatePickerGranularity.date,
            initialValue: DateTime(2026, 1, 15),
            onSelected: (value) => selected = value,
          ),
        ),
      ),
    );

    expect(find.text('2026年1月'), findsOneWidget);
    expect(find.text('29'), findsNWidgets(2));
    await tester.tap(find.text('31').first);
    await tester.pumpAndSettle();
    expect(selected, DateTime(2025, 12, 31));
    expect(find.text('2025年12月'), findsOneWidget);
  });

  testWidgets('date picker alignment defaults to center and can move low', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Future<void> open({SfDialogAlignment? alignment}) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Center(
              child: TextButton(
                onPressed: () {
                  if (alignment == null) {
                    showSfDatePicker(
                      context: context,
                      initialDate: DateTime(2026, 5, 20),
                      useRootNavigator: false,
                    );
                  } else {
                    showSfDatePicker(
                      context: context,
                      initialDate: DateTime(2026, 5, 20),
                      alignment: alignment,
                      useRootNavigator: false,
                    );
                  }
                },
                child: const Text('打开日期'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('打开日期'));
      await tester.pumpAndSettle();
    }

    await open();
    final centerRect = tester.getRect(find.byType(OverlaySurface));
    expect(
      (centerRect.center.dy - tester.view.physicalSize.height / 2).abs(),
      lessThan(1),
    );
    Navigator.of(tester.element(find.byType(Dialog))).pop();
    await tester.pumpAndSettle();

    await open(alignment: SfDialogAlignment.bottom);
    final bottomRect = tester.getRect(find.byType(OverlaySurface));
    expect(bottomRect.bottom, greaterThan(centerRect.bottom));
    expect(bottomRect.bottom, closeTo(tester.view.physicalSize.height - 16, 1));
  });

  testWidgets('renders date range through the unified date picker', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 760));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfDatePicker.range(
            granularity: SfDatePickerGranularity.date,
            initialRange: DateTimeRange(
              start: DateTime(2026, 5, 1),
              end: DateTime(2026, 5, 20),
            ),
          ),
        ),
      ),
    );

    expect(find.text('2026年5月'), findsOneWidget);
    DateTimeRange? changed;
    final picker = tester.widget<SfDatePicker>(find.byType(SfDatePicker));
    final rangePicker = SfDatePicker.range(
      granularity: SfDatePickerGranularity.date,
      initialRange: picker.initialRange,
      onRangeChanged: (range, _) => changed = range,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(body: rangePicker),
      ),
    );
    await tester.tap(find.text('12').first);
    expect(changed, isNotNull);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              final result = await showSfDateRangePicker(
                context: context,
                initialRange: DateTimeRange(
                  start: DateTime(2026, 5, 1),
                  end: DateTime(2026, 5, 20),
                ),
                firstDate: DateTime(2026),
                lastDate: DateTime(2026, 12, 31),
              );
              expect(result, isNull);
            },
            child: const Text('打开'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('12').first);
    await tester.pumpAndSettle();
    expect(find.text('请选择结束日期'), findsOneWidget);
    expect(
      tester.widget<SfButton>(find.widgetWithText(SfButton, '确定')).onPressed,
      isNull,
    );
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

FixedExtentScrollController _wheelController(WidgetTester tester, int column) =>
    tester
            .widget<ListWheelScrollView>(
              find.byType(ListWheelScrollView).at(column),
            )
            .controller!
        as FixedExtentScrollController;

Future<void> _openDateTime(
  WidgetTester tester,
  DateTime initial,
  ValueChanged<DateTime?> onResult, {
  Size size = const Size(360, 780),
  double scale = 1,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);
  await tester.pumpWidget(
    MaterialApp(
      theme: scale > 1 ? AppTheme.dark() : AppTheme.light(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: scale > 1,
        ),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async => onResult(
              await showSfDateTimePicker(
                context: context,
                initialDateTime: initial,
              ),
            ),
            child: const Text('打开'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('打开'));
  await tester.pumpAndSettle();
}
