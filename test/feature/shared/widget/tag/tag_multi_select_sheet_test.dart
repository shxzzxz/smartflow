import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_command_api.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/shared/widget/tag/tag_multi_select_sheet.dart';

const _travel = TagView(id: 'travel', name: '旅行', sortOrder: 0, usageCount: 0);
const _work = TagView(id: 'work', name: '出差', sortOrder: 1, usageCount: 0);

void main() {
  testWidgets('searches existing tags and keeps untagged mutually exclusive', (
    tester,
  ) async {
    TagMultiSelectResult? result;
    await _open(
      tester,
      allowUntagged: true,
      onResult: (value) => result = value,
    );
    await tester.enterText(find.byType(TextField), '旅');
    await tester.pump();
    expect(find.text('旅行'), findsOneWidget);
    expect(find.text('出差'), findsNothing);
    expect(find.text('创建标签“旅”'), findsNothing);
    await tester.tap(find.text('未打标签'));
    await tester.pump();
    await tester.tap(find.text('旅行'));
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(result?.selectedTagIds, {'travel'});
    expect(result?.untaggedOnly, isFalse);
  });

  testWidgets(
    'reuses an exact match and preselects a created tag after retry',
    (tester) async {
      final attempts = <String>[];
      TagMultiSelectResult? result;
      await _open(
        tester,
        onResult: (value) => result = value,
        onCreate: (name) async {
          attempts.add(name);
          if (attempts.length == 1) {
            return const UiActionOutcome.failure(
              UiError(code: 'create', message: '创建失败，请重试'),
            );
          }
          return UiActionOutcome.success(
            TagView(id: 'home', name: name, sortOrder: 2, usageCount: 0),
          );
        },
      );
      await tester.enterText(find.byType(TextField), ' 旅行 ');
      await tester.pump();
      expect(find.text('创建标签“旅行”'), findsNothing);
      await tester.tap(find.text('旅行'));
      await tester.enterText(find.byType(TextField), ' 装修 ');
      await tester.pump();
      await tester.tap(find.text('创建标签“装修”'));
      await tester.pumpAndSettle();
      expect(find.text('创建失败，请重试'), findsOneWidget);
      await tester.tap(find.text('创建标签“装修”'));
      await tester.pumpAndSettle();
      expect(attempts, ['装修', '装修']);
      expect(find.text('创建标签“装修”'), findsNothing);
      expect(
        tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value,
        isTrue,
      );
      await tester.tap(find.text('确定'));
      await tester.pumpAndSettle();
      expect(result?.selectedTagIds, {'travel', 'home'});
    },
  );

  testWidgets('blocks duplicate creation and discards selection on dismissal', (
    tester,
  ) async {
    final pending = Completer<UiActionOutcome<TagView>>();
    final results = <TagMultiSelectResult?>[];
    var calls = 0;
    await _open(
      tester,
      onResult: results.add,
      onCreate: (name) {
        calls++;
        return pending.future;
      },
    );
    await tester.tap(find.text('旅行'));
    await tester.enterText(find.byType(TextField), '装修');
    await tester.pump();
    await tester.tap(find.text('创建标签“装修”'));
    await tester.pump();
    await tester.tap(find.text('创建标签“装修”'));
    expect(calls, 1);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    pending.complete(
      const UiActionOutcome.success(
        TagView(id: 'home', name: '装修', sortOrder: 2, usageCount: 0),
      ),
    );
    await tester.pumpAndSettle();
    expect(results, [null]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('keeps the confirmation button above the keyboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetViewInsets();
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await _open(tester, onResult: (_) {});
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    final keyboardTop =
        tester.view.physicalSize.height / tester.view.devicePixelRatio -
        tester.view.viewInsets.bottom;
    final buttonBottom = tester.getBottomRight(
      find.widgetWithText(SfButton, '确定'),
    );
    expect(buttonBottom.dy, lessThanOrEqualTo(keyboardTop));
  });
}

Future<void> _open(
  WidgetTester tester, {
  required ValueChanged<TagMultiSelectResult?> onResult,
  bool allowUntagged = false,
  Future<UiActionOutcome<TagView>> Function(String)? onCreate,
}) async {
  await tester.pumpWidget(
    MaterialApp(theme: SmartFlowTheme.light(), home: const Scaffold()),
  );
  showTagMultiSelectSheet(
    context: tester.element(find.byType(Scaffold)),
    tags: const [_travel, _work],
    selectedIds: const {},
    allowUntagged: allowUntagged,
    onCreate: onCreate,
  ).then(onResult);
  await tester.pumpAndSettle();
}
