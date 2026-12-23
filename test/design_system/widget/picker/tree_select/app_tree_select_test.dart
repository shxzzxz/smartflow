import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

const _nodes = <SfTreeNode<String>>[
  SfTreeNode(
    key: 'root',
    label: 'Root',
    data: 'root-data',
    children: [
      SfTreeNode(
        key: 'branch',
        label: 'Branch',
        data: 'branch-data',
        children: [SfTreeNode(key: 'leaf', label: 'Leaf', data: 'leaf-data')],
      ),
    ],
  ),
];

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    home: Scaffold(body: child),
  ),
);

void main() {
  testWidgets('multiple selection defaults to independent node selection', (
    tester,
  ) async {
    Set<Object>? selected;
    await _pump(
      tester,
      SfTreeSelect<String>.multiple(
        nodes: _nodes,
        selectedKeys: const {},
        onChanged: (keys) => selected = keys,
      ),
    );

    await tester.tap(find.text('Root'));
    expect(selected, {'root'});
  });

  testWidgets('multiple selection can explicitly link parent and descendants', (
    tester,
  ) async {
    Set<Object>? selected;
    await _pump(
      tester,
      SfTreeSelect<String>.multiple(
        nodes: _nodes,
        selectedKeys: const {},
        selectionBehavior: SfTreeSelectSelectionBehavior.linked,
        onChanged: (keys) => selected = keys,
      ),
    );

    await tester.tap(find.text('Root'));
    expect(selected, {'root', 'branch', 'leaf'});
  });

  testWidgets('linked parents stay half selected after a leaf update', (
    tester,
  ) async {
    var selected = <Object>{'leaf'};
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) => SfTreeSelect<String>.multiple(
          nodes: _nodes,
          selectedKeys: selected,
          selectionBehavior: SfTreeSelectSelectionBehavior.linked,
          initialExpandedKeys: const {'root', 'branch'},
          onChanged: (keys) => setState(() => selected = keys),
        ),
      ),
    );

    final checkboxes = find.byType(SfCheckbox);
    expect(tester.widgetList<SfCheckbox>(checkboxes).map((box) => box.value), [
      null,
      null,
      true,
    ]);
    await tester.tap(find.text('Leaf'));
    await tester.pumpAndSettle();
    expect(selected, isEmpty);
    expect(tester.widgetList<SfCheckbox>(checkboxes).map((box) => box.value), [
      false,
      false,
      false,
    ]);
  });

  testWidgets('expands independently and returns a selectable parent payload', (
    tester,
  ) async {
    SfTreeNode<String>? selected;
    await _pump(
      tester,
      SfTreeSelect<String>.single(
        nodes: _nodes,
        onSelected: (node) => selected = node,
      ),
    );
    await tester.tap(find.byTooltip('展开Root'));
    await tester.pumpAndSettle();
    expect(find.text('Branch'), findsOneWidget);
    expect(selected, isNull);

    await tester.tap(find.text('Root'));
    expect(selected?.data, 'root-data');
    expect(find.text('Branch'), findsOneWidget);
  });

  testWidgets('disabled and nonselectable parents can reveal deep leaves', (
    tester,
  ) async {
    final selected = <String>[];
    await _pump(
      tester,
      SfTreeSelect<String>.single(
        nodes: _nodes,
        isEnabled: (node) => node.key != 'root',
        isSelectable: (node) => node.children.isEmpty,
        onSelected: (node) => selected.add(node.data),
      ),
    );
    await tester.tap(find.text('Root'));
    expect(selected, isEmpty);
    await tester.tap(find.byTooltip('展开Root'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Branch'));
    expect(selected, isEmpty);
    await tester.tap(find.byTooltip('展开Branch'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leaf'));
    expect(selected, ['leaf-data']);
  });

  testWidgets('selection is controlled and accepts a non-string payload', (
    tester,
  ) async {
    const payload = (id: 42, description: 'Record');
    Object? selectedKey;
    Object? result;
    late StateSetter update;
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return SfTreeSelect<({int id, String description})>.single(
            nodes: const [SfTreeNode(key: 42, label: 'Record', data: payload)],
            selectedKey: selectedKey,
            onSelected: (node) => result = node.data,
            trailingBuilder: (_, node) => Text('${node.data.id}'),
          );
        },
      ),
    );
    await tester.tap(find.text('Record'));
    await tester.pump();
    expect(result, payload);
    expect(tester.widget<ListTile>(find.byType(ListTile)).selected, isFalse);
    update(() => selectedKey = 42);
    await tester.pump();
    expect(tester.widget<ListTile>(find.byType(ListTile)).selected, isTrue);
    expect(find.text('42'), findsOneWidget);
  });

  testWidgets('stable keys preserve expansion when data objects are replaced', (
    tester,
  ) async {
    var revision = 0;
    late StateSetter update;
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return SfTreeSelect<String>.single(
            nodes: [
              SfTreeNode(
                key: 'root',
                label: 'Root $revision',
                data: 'root-$revision',
                children: [
                  SfTreeNode(
                    key: 'leaf',
                    label: 'Leaf $revision',
                    data: 'leaf-$revision',
                  ),
                ],
              ),
            ],
            selectedKey: 'leaf',
            onSelected: (_) {},
          );
        },
      ),
    );
    await tester.tap(find.byTooltip('展开Root 0'));
    await tester.pumpAndSettle();
    update(() => revision++);
    await tester.pumpAndSettle();
    expect(find.text('Leaf 1'), findsOneWidget);
    expect(
      tester
          .widget<ListTile>(
            find.ancestor(
              of: find.text('Leaf 1'),
              matching: find.byType(ListTile),
            ),
          )
          .selected,
      isTrue,
    );
  });

  testWidgets('removed branches do not leave stale expansion state', (
    tester,
  ) async {
    var hasChildren = true;
    late StateSetter update;
    await _pump(
      tester,
      StatefulBuilder(
        builder: (context, setState) {
          update = setState;
          return SfTreeSelect<String>.single(
            nodes: [
              SfTreeNode(
                key: 'root',
                label: 'Root',
                data: 'root',
                children: hasChildren ? _nodes.first.children : const [],
              ),
            ],
            initialExpandedKeys: const {'root'},
            onSelected: (_) {},
          );
        },
      ),
    );
    expect(find.text('Branch'), findsOneWidget);
    update(() => hasChildren = false);
    await tester.pump();
    update(() => hasChildren = true);
    await tester.pump();
    expect(find.text('Branch'), findsNothing);
    expect(find.byTooltip('展开Root'), findsOneWidget);
  });

  testWidgets('supports dark large-text layout and a consumer empty message', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: SfTreeSelect<String>.single(
            nodes: _nodes,
            initialExpandedKeys: const {'root', 'branch'},
            onSelected: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Leaf'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _pump(
      tester,
      SfTreeSelect<String>.single(
        nodes: const [],
        emptyMessage: 'No items',
        onSelected: (_) {},
      ),
    );
    expect(find.text('No items'), findsOneWidget);
  });
}
