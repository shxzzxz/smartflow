import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/investment/investment_query_api.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/feature/investment/page/investment_form_page.dart';
import 'package:smartflow/feature/investment/presentation/investment_form_validation.dart';
import 'package:smartflow/feature/investment/view_model/investment_form_view_model.dart';
import 'package:smartflow/feature/shared/view_model/ui_action_outcome.dart';

import '../../helper/ledger_configuration_override.dart';

const _platformTarget = (
  mode: InvestmentFormMode.platform,
  platformId: null,
  productId: null,
  venue: HoldingVenue.exchange,
  activityId: null,
  kind: null,
);

void main() {
  test(
    'rate validation accepts initial exact fractions and rejects invalid rates',
    () {
      for (final value in ['19/20', '0.95', '1']) {
        expect(validateInvestmentRate(value, required: true), isNull);
      }
      for (final value in ['', '0', '-1', 'bad', '1/0']) {
        expect(validateInvestmentRate(value, required: true), isNotNull);
      }
      expect(parseInvestmentRate('19/20'), parseInvestmentRate('0.95'));
    },
  );

  testWidgets('invalid fields show inline errors and prevent submission', (
    tester,
  ) async {
    final model = _ReadyForm(_platformTarget);
    await _show(tester, _platformTarget, model);
    await tester.tap(find.widgetWithText(AppHeaderTextButton, '保存'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: _row('平台名称'), matching: find.text('请输入平台名称。')),
      findsOneWidget,
    );
    expect(find.byType(AppStatusBanner), findsNothing);
    expect(model.submissions, 0);

    await tester.enterText(_field('平台名称'), '有效平台');
    await tester.enterText(_field('CNY'), '-1');
    await tester.pumpAndSettle();
    expect(find.text('请输入平台名称。'), findsNothing);
    expect(
      find.descendant(
        of: _row('CNY'),
        matching: find.text('请输入有效的非负金额，最多保留2位小数。'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(AppHeaderTextButton, '保存'));
    await tester.pumpAndSettle();
    expect(model.submissions, 0);

    await tester.enterText(_field('CNY'), '0');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(AppHeaderTextButton, '保存'));
    await tester.pumpAndSettle();
    expect(model.submissions, 1);
  });

  testWidgets('trade mismatch is inline and blocks submission', (tester) async {
    final target = (
      mode: InvestmentFormMode.activity,
      platformId: 'platform',
      productId: 'product',
      venue: HoldingVenue.exchange,
      activityId: null,
      kind: InvestmentActivityKind.buy,
    );
    final model = _ReadyForm(target);
    await _show(tester, target, model);
    for (final field in [('数量', '2'), ('成交总额', '100'), ('单价', '3')]) {
      await tester.ensureVisible(_field(field.$1));
      await tester.enterText(_field(field.$1), field.$2);
    }
    await tester.tap(find.widgetWithText(AppHeaderTextButton, '保存'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: _row('成交总额'),
        matching: find.text('数量、单价与总额不一致，请核对对账单。'),
      ),
      findsOneWidget,
    );
    expect(model.submissions, 0);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('state updates preserve edited controller text', (tester) async {
    final model = _ReadyForm(_platformTarget, initialName: '原始平台');
    await _show(tester, _platformTarget, model);
    expect(tester.widget<TextField>(_field('平台名称')).controller!.text, '原始平台');
    await tester.enterText(_field('平台名称'), '用户编辑');
    model.selectPlatform('other');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_field('平台名称')).controller!.text, '用户编辑');
  });
}

Finder _row(String label) => find.byWidgetPredicate(
  (widget) => widget is AppPlainTextFormRow && widget.label == label,
);

Finder _field(String label) =>
    find.descendant(of: _row(label), matching: find.byType(TextField));

Future<void> _show(
  WidgetTester tester,
  InvestmentFormTarget target,
  _ReadyForm model,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        testLedgerConfigurationOverride(),
        investmentFormViewModelProvider(target).overrideWith(() => model),
      ],
      child: MaterialApp(
        theme: SmartFlowTheme.light(),
        home: InvestmentFormPage(target: target),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _ReadyForm extends InvestmentFormViewModel {
  _ReadyForm(super.target, {this.initialName = ''});
  final String initialName;
  int submissions = 0;

  @override
  InvestmentFormState build() => InvestmentFormState(
    loading: false,
    mode: target.mode,
    occurredAt: DateTime(2026, 12, 11),
    initialValues: InvestmentFormInitialValues(name: initialName),
    snapshot: const InvestmentSnapshot(
      platforms: [],
      products: [],
      holdings: [],
      accounts: [],
    ),
  );

  @override
  Future<void> suggestRates(Set<Currency> currencies) async {}

  @override
  Future<UiActionOutcome<String>> submit(InvestmentFormInput input) async {
    submissions++;
    return const UiActionOutcome.failure(
      UiError(code: 'test', message: '页面测试无需导航。'),
    );
  }
}
