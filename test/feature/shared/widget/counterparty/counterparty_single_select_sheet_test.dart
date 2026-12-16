import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';
import 'package:smartflow/feature/shared/widget/counterparty/counterparty_single_select_sheet.dart';

const _market = CounterpartyView(id: 'market', name: '超市');
const _cafe = CounterpartyView(id: 'cafe', name: '咖啡馆');

void main() {
  testWidgets('existing-only mode distinguishes clearing from cancelling', (
    tester,
  ) async {
    final results = <CounterpartySelection?>[];
    await _open(tester, onResult: results.add);
    await tester.enterText(find.byType(TextField), '咖啡馆');
    await tester.pump();
    expect(find.text('创建对手方“咖啡馆”'), findsNothing);
    await tester.tap(find.text('不设置'));
    await tester.pumpAndSettle();
    expect(results.single, isNotNull);
    expect(results.single!.counterpartyId, isNull);
    await _open(tester, onResult: results.add);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(results.last, isNull);
  });

  testWidgets(
    'offers existing match and returns created counterparty after retry',
    (tester) async {
      final attempts = <String>[];
      CounterpartySelection? result;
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
          return const UiActionOutcome.success(_cafe);
        },
      );
      await tester.enterText(find.byType(TextField), ' 超市 ');
      await tester.pump();
      expect(find.text('创建对手方“超市”'), findsNothing);
      expect(find.text('超市'), findsOneWidget);
      await tester.enterText(find.byType(TextField), ' 咖啡馆 ');
      await tester.pump();
      await tester.tap(find.text('创建对手方“咖啡馆”'));
      await tester.pumpAndSettle();
      expect(find.text('创建失败，请重试'), findsOneWidget);
      await tester.tap(find.text('创建对手方“咖啡馆”'));
      await tester.pumpAndSettle();
      expect(attempts, ['咖啡馆', '咖啡馆']);
      expect(result?.counterparty, _cafe);
      expect(find.text('选择对手方'), findsNothing);
    },
  );

  testWidgets('completion during dismissal does not pop the calling route', (
    tester,
  ) async {
    final pending = Completer<UiActionOutcome<CounterpartyView>>();
    final results = <CounterpartySelection?>[];
    await _open(tester, onResult: results.add, onCreate: (_) => pending.future);
    await tester.enterText(find.byType(TextField), '咖啡馆');
    await tester.pump();
    await tester.tap(find.text('创建对手方“咖啡馆”'));
    await tester.pump();
    expect(find.text('正在创建…'), findsOneWidget);
    await tester.binding.handlePopRoute();
    pending.complete(const UiActionOutcome.success(_cafe));
    await tester.pumpAndSettle();
    expect(results, [null]);
    expect(find.text('交易表单'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _open(
  WidgetTester tester, {
  required ValueChanged<CounterpartySelection?> onResult,
  Future<UiActionOutcome<CounterpartyView>> Function(String)? onCreate,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: SmartFlowTheme.light(),
      home: const Scaffold(body: Text('交易表单')),
    ),
  );
  showCounterpartySingleSelectSheet(
    context: tester.element(find.byType(Scaffold)),
    counterparties: const [_market],
    selectedId: _market.id,
    onCreate: onCreate,
  ).then(onResult);
  await tester.pumpAndSettle();
}
