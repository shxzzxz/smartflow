import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/design_system.dart';

const _options = [
  SfChipOption(value: 0, label: '按月'),
  SfChipOption(value: 1, label: '按年'),
];

void main() {
  for (final inForm in [false, true]) {
    for (final enabled in [false, true]) {
      testWidgets(
        'disabled chips dim once and keep selection (form=$inForm, enabled=$enabled)',
        (tester) async {
          final changes = <int>[];
          final onChanged = enabled ? null : changes.add;
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: inForm
                    ? SfFormItem(
                        enabled: enabled && onChanged != null,
                        label: '周期',
                        child: SfChipGroup<int>.single(
                          options: _options,
                          selected: 1,
                          enabled: enabled,
                          onChanged: onChanged,
                        ),
                      )
                    : SfChipGroup<int>.single(
                        options: _options,
                        selected: 1,
                        enabled: enabled,
                        onChanged: onChanged,
                      ),
              ),
            ),
          );

          final layers = find.ancestor(
            of: find.text('按年'),
            matching: find.byType(Opacity),
          );
          expect(layers, findsOneWidget);
          expect(
            tester.widget<Opacity>(layers).opacity,
            AppFormTokens.disabledOpacity,
          );
          expect(
            tester.getSemantics(find.bySemanticsLabel('按年')),
            isSemantics(
              isSelected: true,
              hasEnabledState: true,
              isEnabled: false,
              hasTapAction: false,
            ),
          );
          await tester.tap(find.text('按月'), warnIfMissed: false);
          expect(changes, isEmpty);
        },
      );
    }
  }

  testWidgets(
    'form validates, syncs external changes and resets to its first value',
    (tester) async {
      final form = GlobalKey<FormState>();
      final changes = <int>[];
      var selected = 0;
      late StateSetter rebuild;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: StatefulBuilder(
                builder: (context, setState) {
                  rebuild = setState;
                  return SfControlledFormField<int>(
                    value: selected,
                    builder: (context, current, error, change) => SfFormItem(
                      label: '周期',
                      errorText: error,
                      supportingText: '请选择周期',
                      child: SfChipGroup<int>.single(
                        options: _options,
                        selected: current!,
                        onChanged: change,
                      ),
                    ),
                    validator: (value) => value == 1 ? null : '仅支持按年',
                    onChanged: (value) {
                      changes.add(value!);
                      setState(() => selected = value);
                    },
                  );
                },
              ),
            ),
          ),
        ),
      );
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('仅支持按年'), findsOneWidget);
      expect(find.text('请选择周期'), findsNothing);
      rebuild(() => selected = 1);
      await tester.pump();
      expect(form.currentState!.validate(), isTrue);
      expect(changes, isEmpty);
      await tester.tap(find.text('按月'));
      await tester.pump();
      await tester.tap(find.text('按年'));
      await tester.pump();
      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(changes, [0, 1, 0]);
      expect(find.text('请选择周期'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('按月')),
        isSemantics(isSelected: true),
      );
    },
  );

  testWidgets(
    'nullable filter wraps and switches to equal widths with large text',
    (tester) async {
      final changes = <int?>[];
      Future<void> pump(SfChipLayout layout, int? selected) =>
          tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.dark(),
              home: Scaffold(
                body: MediaQuery(
                  data: const MediaQueryData(textScaler: TextScaler.linear(2)),
                  child: SizedBox(
                    width: 180,
                    child: SfChipGroup<int?>.single(
                      options: const [
                        SfChipOption(value: null, label: '全部'),
                        ..._options,
                      ],
                      layout: layout,
                      selected: selected,
                      onChanged: changes.add,
                    ),
                  ),
                ),
              ),
            ),
          );
      await pump(SfChipLayout.wrap, 1);
      expect(
        tester.getTopLeft(find.text('按年')).dy,
        greaterThan(tester.getTopLeft(find.text('全部')).dy),
      );
      final all = tester.getSemantics(find.bySemanticsLabel('全部'));
      expect(
        all,
        isSemantics(hasTapAction: true, isSelected: false, isEnabled: true),
      );
      await tester.tap(find.text('全部'));
      expect(changes, [null]);
      await pump(SfChipLayout.equalWidth, changes.single);
      expect(
        tester.getSemantics(find.bySemanticsLabel('全部')),
        isSemantics(isSelected: true),
      );
      final cells = find.descendant(
        of: find.byType(SfChipGroup<int?>),
        matching: find.byType(InkWell),
      );
      expect(tester.getSize(cells.first), tester.getSize(cells.last));
      expect(
        tester.getTopLeft(cells.first).dy,
        tester.getTopLeft(cells.last).dy,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('reducing motion finishes the active selection transition', (
    tester,
  ) async {
    Future<void> pump(int selected, {bool reduce = false}) => tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: SfChipGroup<int>.single(
              options: _options,
              selected: selected,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    final surface = find
        .ancestor(of: find.text('按年'), matching: find.byType(Material))
        .first;
    Color? color() => tester.widget<Material>(surface).color;
    await pump(0);
    final start = color();
    final target = Theme.of(tester.element(surface)).colorScheme.primary
        .withValues(alpha: AppComponentTokens.selectedContainerOpacity);
    await pump(1);
    await tester.pump(AppMotion.durationStandard ~/ 2);
    expect(color(), isNot(start));
    expect(color(), isNot(target));
    await pump(1, reduce: true);
    expect(color(), target);
    await pump(0, reduce: true);
    expect(color(), start);
  });
}
