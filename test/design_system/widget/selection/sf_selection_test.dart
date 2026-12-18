import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  Widget host(Widget child, {double width = 260}) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: SizedBox(width: width, child: child),
      ),
    ),
  );

  testWidgets('dragging a row switch commits once and loading blocks input', (
    tester,
  ) async {
    final changes = <bool>[];
    await tester.pumpWidget(
      host(
        AppSettingsSwitchRow(label: '同步', value: false, onChanged: changes.add),
      ),
    );
    await tester.drag(find.byType(SfSwitch), const Offset(38, 0));
    await tester.pumpAndSettle();
    expect(changes, [true]);
    await tester.pumpWidget(
      host(SfSwitch(value: true, loading: true, onChanged: changes.add)),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(SfSwitch));
    await tester.drag(find.byType(SfSwitch), const Offset(-38, 0));
    expect(changes, [true]);
  });

  testWidgets('mixed checkbox selects all, checked checkbox clears', (
    tester,
  ) async {
    final changes = <bool>[];
    for (final value in [null, true, false]) {
      await tester.pumpWidget(
        host(SfCheckbox(value: value, onChanged: changes.add)),
      );
      await tester.tap(find.byType(SfCheckbox));
    }
    expect(changes, [true, false, true]);
  });

  testWidgets('radio group skips disabled options and allows deselection', (
    tester,
  ) async {
    int? selected = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (_, update) => RadioGroup<int>(
            groupValue: selected,
            onChanged: (value) => update(() => selected = value),
            child: const Row(
              children: [
                SfRadio(value: 0, autofocus: true),
                SfRadio(value: 1, enabled: false),
                SfRadio(value: 2, toggleable: true),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(selected, 2);
    await tester.tap(find.byType(SfRadio<int>).last);
    await tester.pumpAndSettle();
    expect(selected, isNull);
  });

  testWidgets('slider returns the snapped value in both callbacks', (
    tester,
  ) async {
    final changes = <double>[];
    await tester.pumpWidget(
      host(
        SfSlider(
          value: .2,
          keyPoints: const [.5],
          onChangeStart: changes.add,
          onChanged: changes.add,
          onChangeEnd: changes.add,
        ),
      ),
    );
    await tester.tapAt(
      tester.getCenter(find.byType(SfSlider)) + const Offset(3, 0),
    );
    expect(changes, [.2, .5, .5]);
    await tester.pumpAndSettle();
  });

  testWidgets('keyboard moves a single step away from a magnetic point', (
    tester,
  ) async {
    final changes = <double>[];
    await tester.pumpWidget(
      host(
        SfSlider(
          value: .5,
          keyPoints: const [.5],
          autofocus: true,
          divisions: 100,
          onChanged: changes.add,
          onChangeEnd: changes.add,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(changes, [.51, .51]);
  });

  testWidgets('chip removal is independent of selection and trailing content', (
    tester,
  ) async {
    final changes = <bool>[];
    var removed = 0;
    await tester.pumpWidget(
      host(
        SfChip(
          label: '通勤',
          selected: false,
          trailing: const Text('2'),
          onSelected: changes.add,
          onRemoved: () => removed++,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(removed, 1);
    expect(changes, isEmpty);
    await tester.tap(find.text('通勤'));
    expect(changes, [true]);
  });

  testWidgets(
    'multi selection enforces limits without mutating the caller set',
    (tester) async {
      final initial = {1};
      var selected = initial;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (_, update) => SfChipGroup<int>.multiple(
              options: [
                for (var i = 1; i <= 3; i++)
                  SfChipOption(value: i, label: '选项$i'),
              ],
              selected: selected,
              selectionRequired: true,
              maxSelections: 2,
              onChanged: (value) => update(() => selected = value),
            ),
          ),
        ),
      );
      await tester.tap(find.text('选项1'), warnIfMissed: false);
      expect(selected, {1});
      await tester.tap(find.text('选项2'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('选项3'), warnIfMissed: false);
      expect(selected, {1, 2});
      expect(initial, {1});
    },
  );

  testWidgets('wrap expands, collapses and reflows after deletion', (
    tester,
  ) async {
    Future<void> pump(int first) => tester.pumpWidget(
      host(
        SfChipGroup<int>.single(
          options: [
            for (var i = first; i < 7; i++)
              SfChipOption(value: i, label: '选项$i'),
          ],
          selected: 2,
          collapsedMaxRows: 1,
          onChanged: (_) {},
        ),
        width: 190,
      ),
    );
    await pump(0);
    await tester.pumpAndSettle();
    expect(find.text('选项6').hitTestable(), findsNothing);
    await tester.tap(find.text('展开'));
    await tester.pumpAndSettle();
    expect(find.text('选项6').hitTestable(), findsOneWidget);
    final start = tester.getTopLeft(find.text('选项1'));
    await pump(1);
    await tester.pump(const Duration(milliseconds: 70));
    final middle = tester.getTopLeft(find.text('选项1'));
    await tester.pumpAndSettle();
    expect(middle, isNot(start));
    expect(middle, isNot(tester.getTopLeft(find.text('选项1'))));
    await tester.tap(find.text('收起'));
    await tester.pumpAndSettle();
    expect(find.text('选项6').hitTestable(), findsNothing);
  });
}
