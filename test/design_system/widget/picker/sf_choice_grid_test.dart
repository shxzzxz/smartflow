import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('renders untitled text items and preserves disabled selection', (
    tester,
  ) async {
    Set<String>? changed;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfChoiceGrid<String>.multiple(
            groups: const [
              SfChoiceGridGroup(
                id: 'plain',
                items: [
                  SfChoiceGridItem(
                    id: 'locked',
                    value: 'value',
                    label: '纯文本项',
                    enabled: false,
                  ),
                ],
              ),
            ],
            selectedIds: const {'locked'},
            onSelectionChanged: (ids) => changed = ids,
          ),
        ),
      ),
    );

    expect(find.text('纯文本项'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('app-choice-grid-group-plain')),
      findsNothing,
    );
    expect(find.byType(Icon), findsNothing);
    expect(
      tester.getSemantics(find.bySemanticsLabel('纯文本项')),
      isSemantics(isSelected: true, isEnabled: false, hasTapAction: false),
    );
    await tester.tap(find.text('纯文本项'));
    expect(changed, isNull);
  });

  testWidgets('multiple grid displays selected IDs without a change callback', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SfChoiceGrid<String>.multiple(
            groups: const [
              SfChoiceGridGroup(
                id: 'plain',
                items: [
                  SfChoiceGridItem(
                    id: 'selected',
                    value: 'value',
                    label: '已选项',
                  ),
                ],
              ),
            ],
            selectedIds: const {'selected'},
          ),
        ),
      ),
    );

    expect(
      tester.getSemantics(find.bySemanticsLabel('已选项')),
      isSemantics(isSelected: true, isEnabled: false, hasTapAction: false),
    );
  });

  testWidgets('multiple mode returns the updated stable id set', (
    tester,
  ) async {
    Set<String>? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: SizedBox(
            width: 328,
            child: SfChoiceGrid<String>.multiple(
              groups: [_group(2)],
              selectedIds: const {'item-0'},
              onSelectionChanged: (value) => selected = value,
            ),
          ),
        ),
      ),
    );

    await tester.tap(_item(1));
    expect(selected, {'item-0', 'item-1'});
  });

  testWidgets('fits four aligned columns inside a 360dp phone sheet', (
    tester,
  ) async {
    await tester.pumpWidget(_app(width: 328));

    final grid = find.byKey(const ValueKey('app-choice-grid-expense'));
    final first = tester.getRect(_item(0));
    final fifth = tester.getRect(_item(4));
    expect(first.size, const Size(76, 52));
    expect(tester.getRect(_item(1)).left - first.right, closeTo(8, 0.001));
    expect(tester.getRect(_item(3)).top, first.top);
    expect(fifth.top - first.bottom, 8);
    expect(fifth.left, first.left);
    expect(fifth.size, first.size);
    expect(tester.getSize(grid).height, 112);
  });

  testWidgets('adds the eighth column exactly when it fits', (tester) async {
    await tester.pumpWidget(_app(width: 567, itemCount: 8));
    expect(
      tester.getRect(_item(7)).top,
      greaterThan(tester.getRect(_item(0)).bottom),
    );
    await tester.pumpWidget(_app(width: 568, itemCount: 8));
    expect(tester.getRect(_item(7)).top, tester.getRect(_item(0)).top);
    expect(tester.getSize(_item(7)).width, 64);
  });

  testWidgets(
    'keeps a four-character account name on one line at minimum width',
    (tester) async {
      await tester.pumpWidget(_app(width: 352, firstLabel: '中国银行'));
      expect(tester.getSize(_item(0)), const Size(64, 52));
      expect(
        tester.getSize(find.text('中国银行')).height,
        tester.getSize(find.text('1')).height,
      );
    },
  );

  testWidgets('wraps a long label and grows only its own row', (tester) async {
    await tester.pumpWidget(_app(width: 328, firstLabel: '消费分期账户'));
    expect(_itemHeight(tester, 0), greaterThan(52));
    expect(_itemHeight(tester, 3), _itemHeight(tester, 0));
    expect(_itemHeight(tester, 4), 52);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduces columns and grows items for large text', (tester) async {
    await tester.pumpWidget(
      _app(width: 328, textScaler: const TextScaler.linear(2)),
    );

    final first = tester.getRect(_item(0));
    expect(first.height, greaterThan(52));
    expect(tester.getRect(_item(1)).top, first.top);
    expect(tester.getRect(_item(2)).top - first.bottom, 8);
    expect(tester.takeException(), isNull);
  });

  testWidgets('separates groups by 12dp and titles from items by 8dp', (
    tester,
  ) async {
    await tester.pumpWidget(_app(width: 328, secondGroup: true));
    final grid = tester.getRect(
      find.byKey(const ValueKey('app-choice-grid-expense')),
    );
    final header = tester.getRect(
      find.byKey(const ValueKey('app-choice-grid-group-income')),
    );
    final nextGrid = tester.getRect(
      find.byKey(const ValueKey('app-choice-grid-income')),
    );
    expect(header.top - grid.bottom, 12);
    expect(nextGrid.top - header.bottom, 8);
  });

  testWidgets('reports the selected item value', (tester) async {
    String? selectedValue;
    await tester.pumpWidget(
      _app(
        width: 328,
        itemCount: 2,
        onSelected: (item) => selectedValue = item.value,
      ),
    );

    await tester.tap(_item(1));

    expect(selectedValue, 'item-1');
  });

  testWidgets(
    'disabled grid keeps the selected item readable without an action',
    (tester) async {
      await tester.pumpWidget(_app(width: 328, selectedId: 'item-1'));
      expect(
        tester.getSemantics(find.bySemanticsLabel('1')),
        isSemantics(
          isSelected: true,
          isEnabled: false,
          hasEnabledState: true,
          hasTapAction: false,
        ),
      );
      expect(tester.widget<InkWell>(_item(0)).onTap, isNull);
      await tester.pumpWidget(
        _app(width: 328, selectedId: 'item-0', onSelected: (_) {}),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('0')),
        isSemantics(isSelected: true, isEnabled: true, hasTapAction: true),
      );
    },
  );

  testWidgets('renders grid items without borders', (tester) async {
    await tester.pumpWidget(
      _app(width: 328, itemCount: 2, selectedId: 'item-0'),
    );

    for (var index = 0; index < 2; index++) {
      final material = tester.widget<Material>(
        find.ancestor(of: _item(index), matching: find.byType(Material)).first,
      );
      expect((material.shape! as RoundedRectangleBorder).side, BorderSide.none);
    }
  });
}

Widget _app({
  required double width,
  int itemCount = 6,
  String? firstLabel,
  bool secondGroup = false,
  TextScaler textScaler = TextScaler.noScaling,
  String? selectedId,
  ValueChanged<SfChoiceGridItem<String>>? onSelected,
}) {
  return MaterialApp(
    theme: AppTheme.light(),
    home: MediaQuery(
      data: MediaQueryData(textScaler: textScaler),
      child: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: SfChoiceGrid<String>(
              groups: [
                _group(itemCount, firstLabel: firstLabel),
                if (secondGroup) _group(1, id: 'income'),
              ],
              selectedId: selectedId,
              onSelected: onSelected,
            ),
          ),
        ),
      ),
    ),
  );
}

SfChoiceGridGroup<String> _group(
  int itemCount, {
  String id = 'expense',
  String? firstLabel,
}) {
  return SfChoiceGridGroup(
    id: id,
    label: id,
    items: [
      for (var index = 0; index < itemCount; index++)
        SfChoiceGridItem(
          id: 'item-$index',
          value: 'item-$index',
          label: index == 0 && firstLabel != null ? firstLabel : '$index',
          iconBuilder: (context, size) => Icon(Icons.circle, size: size),
        ),
    ],
  );
}

Finder _item(int index) {
  return find.byKey(ValueKey('app-choice-grid-item-expense-item-$index'));
}

double _itemHeight(WidgetTester tester, int index) {
  return tester.getSize(_item(index)).height;
}
