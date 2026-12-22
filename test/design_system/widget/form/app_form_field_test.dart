import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/design_system/design_system.dart';

void main() {
  group('syncTextControllerText', () {
    test('does not touch selection when text is unchanged', () {
      final controller = TextEditingController(text: '12.34');
      controller.selection = const TextSelection.collapsed(offset: 2);

      syncTextControllerText(controller, '12.34');

      expect(controller.text, '12.34');
      expect(controller.selection.baseOffset, 2);
    });

    test('updates text and moves cursor to the end', () {
      final controller = TextEditingController(text: '1');
      controller.selection = const TextSelection.collapsed(offset: 0);

      syncTextControllerText(controller, '123');

      expect(controller.text, '123');
      expect(controller.selection.baseOffset, 3);
    });
  });

  group('SfSelectField.menu', () {
    testWidgets('routes user changes through field state and resets value', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      final changes = <String?>[];
      var value = 'a';

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Form(
                  key: formKey,
                  child: SfSelectField<String>.menu(
                    value: value,
                    options: const [
                      SfSelectOption(value: 'a', label: 'Alpha'),
                      SfSelectOption(value: 'b', label: 'Beta'),
                    ],
                    onChanged: (next) {
                      changes.add(next);
                      setState(() => value = next);
                    },
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.byType(SfSelectMenu<String?>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beta').last);
      await tester.pumpAndSettle();

      expect(value, 'b');
      expect(changes, ['b']);

      formKey.currentState!.reset();
      await tester.pump();

      expect(value, 'a');
      expect(changes, ['b', 'a']);
      expect(
        tester
            .widget<SfSelectMenu<String?>>(find.byType(SfSelectMenu<String?>))
            .value,
        'a',
      );
    });

    testWidgets('uses programmatic value updates for validation', (
      tester,
    ) async {
      final formKey = GlobalKey<FormState>();
      late StateSetter updateHost;
      String? validatedValue;
      var value = 'a';

      await tester.pumpWidget(
        MaterialApp(
          home: StatefulBuilder(
            builder: (context, setState) {
              updateHost = setState;
              return Scaffold(
                body: Form(
                  key: formKey,
                  child: SfSelectField<String>.menu(
                    value: value,
                    options: const [
                      SfSelectOption(value: 'a', label: 'Alpha'),
                      SfSelectOption(value: 'b', label: 'Beta'),
                    ],
                    onChanged: (_) {},
                    validator: (candidate) {
                      validatedValue = candidate;
                      return candidate == 'b' ? null : '请选择 Beta';
                    },
                  ),
                ),
              );
            },
          ),
        ),
      );

      updateHost(() => value = 'b');
      await tester.pump();

      expect(formKey.currentState!.validate(), isTrue);
      expect(validatedValue, 'b');
      expect(
        tester
            .widget<SfSelectMenu<String?>>(find.byType(SfSelectMenu<String?>))
            .value,
        'b',
      );
    });

    testWidgets('is non-interactive without an external change handler', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SfSelectField<String>.menu(
              value: 'a',
              options: const [
                SfSelectOption(value: 'a', label: 'Alpha'),
                SfSelectOption(value: 'b', label: 'Beta'),
              ],
              onChanged: null,
            ),
          ),
        ),
      );

      expect(
        tester
            .widget<SfSelectMenu<String?>>(find.byType(SfSelectMenu<String?>))
            .onChanged,
        isNull,
      );
    });
  });

  testWidgets('SfTextField saves the latest focused text', (tester) async {
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(text: 'old');
    addTearDown(controller.dispose);
    String? saved;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: SfTextField(
              variant: SfFieldVariant.plain,
              clearButtonMode: SfClearButtonMode.never,
              controller: controller,
              onSaved: (value) => saved = value,
            ),
          ),
        ),
      ),
    );

    await tester.enterText(find.byType(SfTextField), 'latest');
    formKey.currentState!.save();

    expect(saved, 'latest');
  });

  testWidgets(
    'section mixes layouts and disabling preserves the draft and reset value',
    (tester) async {
      final form = GlobalKey<FormState>();
      var enabled = true;
      var tapped = 0;
      late StateSetter update;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: form,
              child: StatefulBuilder(
                builder: (context, rebuild) {
                  update = rebuild;
                  return SfFormSection(
                    enabled: enabled,
                    labelWidth: 108,
                    divider: SfFormDivider.inset,
                    children: [
                      SfTextField(label: '名称', initialValue: '原值'),
                      SfTextField(label: '备注', layout: SfFormLayout.vertical),
                      SfFormItem.value(
                        label: '账本',
                        value: '日常',
                        onTap: () => tapped++,
                      ),
                      SfFormItem.toggle(
                        label: '开关',
                        value: true,
                        onChanged: (_) => tapped++,
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
      final first = find.byType(TextField).first;
      expect(
        tester.getTopLeft(first).dx - tester.getTopLeft(find.text('名称')).dx,
        108,
      );
      expect(
        tester.getBottomLeft(find.text('备注')).dy,
        lessThan(tester.getTopLeft(find.byType(TextField).last).dy),
      );
      await tester.enterText(first, '草稿');
      update(() => enabled = false);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(first).enabled, isFalse);
      expect(tester.widget<SfSwitch>(find.byType(SfSwitch)).onChanged, isNull);
      await tester.tap(find.text('日常'), warnIfMissed: false);
      expect(tapped, 0);
      update(() => enabled = true);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(first).controller!.text, '草稿');
      form.currentState!.reset();
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(first).controller!.text, '原值');
    },
  );

  testWidgets('password visibility, clear and reset keep a single form value', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final changes = <String>[];
    var clears = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: form,
            child: SfTextField.password(
              label: '密码',
              initialValue: 'secret',
              focusNode: focus,
              onChanged: changes.add,
              onClear: () => clears++,
            ),
          ),
        ),
      ),
    );
    TextField input() => tester.widget<TextField>(find.byType(TextField));
    expect(input().obscureText, isTrue);
    await tester.tap(find.byType(TextField));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('显示密码'));
    await tester.pumpAndSettle();
    expect(input().obscureText, isFalse);
    await tester.tap(find.byTooltip('清空密码'));
    await tester.pumpAndSettle();
    expect(changes, ['']);
    expect(clears, 1);
    expect(focus.hasFocus, isTrue);
    form.currentState!.reset();
    await tester.pumpAndSettle();
    expect(input().obscureText, isTrue);
    expect(input().controller!.text, 'secret');
  });

  testWidgets(
    'nullable menu, picker cancellation and explicit clear are distinct',
    (tester) async {
      final selections = <String?>[];
      String? group = 'work';
      var clears = 0;
      late ValueChanged<String?> select;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, update) {
                void change(String? value) {
                  selections.add(value);
                  update(() => group = value);
                }

                return Column(
                  children: [
                    SfSelectField<String?>.menu(
                      label: '分组',
                      value: group,
                      options: const [
                        SfSelectOption(value: null, label: '未分组'),
                        SfSelectOption(value: 'work', label: '工作'),
                      ],
                      onChanged: change,
                    ),
                    SfSelectField<String>.picker(
                      label: '外部选择',
                      value: group,
                      placeholder: '请选择',
                      clearable: true,
                      onPick: (callback) => select = callback,
                      onChanged: change,
                      onClear: () => clears++,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.tap(find.text('外部选择'));
      await tester.pumpAndSettle();
      expect(selections, isEmpty);
      await tester.tap(find.text('分组'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('未分组'));
      await tester.pumpAndSettle();
      expect(selections, [null]);
      expect(clears, 0);
      expect(find.text('未分组'), findsOneWidget);
      await tester.tap(find.text('外部选择'));
      select('work');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('清空选择'));
      await tester.pumpAndSettle();
      expect(selections, [null, 'work', null]);
      expect(clears, 1);
    },
  );

  testWidgets('search clears in place and cancels by releasing focus', (
    tester,
  ) async {
    final changes = <String>[];
    final focus = FocusNode();
    addTearDown(focus.dispose);
    var cancels = 0;
    var clears = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SfSearchField(
            centered: true,
            focusNode: focus,
            cancelButtonMode: SfCancelButtonMode.focused,
            onChanged: changes.add,
            onClear: () => clears++,
            onCancel: () => cancels++,
          ),
        ),
      ),
    );
    final idle = tester.getCenter(find.text('搜索')).dx;
    expect(find.text('取消'), findsNothing);
    await tester.tapAt(
      tester.getTopLeft(find.byType(SfSearchField)) + const Offset(20, 12),
    );
    await tester.pumpAndSettle();
    expect(tester.getCenter(find.text('搜索')).dx, lessThan(idle));
    await tester.enterText(find.byType(TextField), '餐饮');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('清除搜索'));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    await tester.enterText(find.byType(TextField), '购物');
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isFalse);
    expect(clears, 1);
    expect(cancels, 1);
    expect(changes, ['餐饮', '', '购物', '']);
    expect(find.text('取消'), findsNothing);
  });

  testWidgets('large text, reduced motion and grapheme limits work together', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: const MediaQueryData(
              textScaler: TextScaler.linear(2),
              disableAnimations: true,
              highContrast: true,
            ),
            child: SizedBox(
              width: 260,
              child: SfFormSection(
                children: [
                  SfTextField(label: '备注', maxLength: 2, maxLines: null),
                  SfTextField.password(
                    label: '密码',
                    initialValue: 'x',
                    readOnly: true,
                    clearButtonMode: SfClearButtonMode.always,
                  ),
                  const SfSearchField(
                    hintText: '搜索账单',
                    cancelButtonMode: SfCancelButtonMode.always,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField).first, '👩‍💻甲乙');
    await tester.pump();
    expect(find.text('2/2'), findsOneWidget);
    expect(find.text('👩‍💻甲'), findsOneWidget);
    expect(find.byTooltip('清空密码'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
