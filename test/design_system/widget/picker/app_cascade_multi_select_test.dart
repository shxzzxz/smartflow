import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  testWidgets('shows linked cascade columns for the selected path', (
    tester,
  ) async {
    await tester.pumpWidget(
      _TestHost(
        onResult: (_) {},
        selectedValues: const {},
        nodes: const [
          SfPickerOption(
            value: 'parent',
            label: '父级',
            children: [
              SfPickerOption(
                value: 'child',
                label: '子级',
                children: [SfPickerOption(value: 'grandchild', label: '孙级')],
              ),
            ],
          ),
        ],
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-0')),
        matching: find.text('父级'),
      ),
      findsOneWidget,
    );
    expect(find.text('子级'), findsNothing);
    expect(find.text('孙级'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-0')),
        matching: find.text('父级'),
      ),
    );
    await tester.pump();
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
    expect(find.text('孙级'), findsNothing);

    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-1')),
        matching: find.text('子级'),
      ),
    );
    await tester.pump();
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-0')),
        matching: find.text('父级'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-1')),
        matching: find.text('子级'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('sf-cascader-options-2')),
        matching: find.text('孙级'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('selecting a parent selects every descendant', (tester) async {
    Set<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () async {
                  result = await showSfMultiCascaderSheet<String>(
                    context: context,
                    title: '选择项目',
                    options: const [
                      SfPickerOption(
                        value: 'parent',
                        label: '父级',
                        children: [
                          SfPickerOption(
                            value: 'child',
                            label: '子级',
                            children: [
                              SfPickerOption(value: 'grandchild', label: '孙级'),
                            ],
                          ),
                        ],
                      ),
                    ],
                    selectedValues: const {},
                  );
                },
                child: const Text('打开'),
              );
            },
          ),
        ),
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(SfCheckbox).first);
    await tester.pump();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    expect(result, {'parent', 'child', 'grandchild'});
  });

  testWidgets('clear removes every selected value', (tester) async {
    Set<String>? result;
    await tester.pumpWidget(
      _TestHost(
        onResult: (value) => result = value,
        selectedValues: const {'parent', 'child'},
      ),
    );

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清除'));
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    expect(result, isEmpty);
  });

  testWidgets('all selects every available value', (tester) async {
    Set<String>? result;
    await tester.pumpWidget(_TestHost(onResult: (value) => result = value));

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('全部'));
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();

    expect(result, {'parent', 'child'});
  });

  testWidgets(
    'group nodes select descendants without returning a group value',
    (tester) async {
      Set<String>? result;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () async {
                    result = await showSfMultiCascaderSheet<String>(
                      context: context,
                      title: '选择项目',
                      options: const [
                        SfPickerOption(
                          value: null,
                          label: '分组',
                          children: [
                            SfPickerOption(value: 'child', label: '子级'),
                          ],
                        ),
                      ],
                      selectedValues: const {},
                    );
                  },
                  child: const Text('打开'),
                );
              },
            ),
          ),
        ),
      );

      await tester.tap(find.text('打开'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('分组'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SfCheckbox).first);
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();

      expect(result, {'child'});
    },
  );
}

class _TestHost extends StatelessWidget {
  const _TestHost({
    required this.onResult,
    this.selectedValues = const {},
    this.nodes = const [
      SfPickerOption(
        value: 'parent',
        label: '父级',
        children: [SfPickerOption(value: 'child', label: '子级')],
      ),
    ],
  });

  final ValueChanged<Set<String>?> onResult;
  final Set<String> selectedValues;
  final List<SfPickerOption<String>> nodes;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            return TextButton(
              onPressed: () async {
                onResult(
                  await showSfMultiCascaderSheet<String>(
                    context: context,
                    title: '选择项目',
                    options: nodes,
                    selectedValues: selectedValues,
                  ),
                );
              },
              child: const Text('打开'),
            );
          },
        ),
      ),
    );
  }
}
