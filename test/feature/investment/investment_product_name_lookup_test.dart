import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/financial_data_providers.dart';
import 'package:smartflow/application/investment/investment_api.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/app_plain_form_field.dart';
import 'package:smartflow/feature/investment/page/investment_form_page.dart';
import 'package:smartflow/feature/investment/view_model/investment_form_view_model.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/product_names.dart';
import 'package:smartflow/infrastructure/shared/financial_data/market/security_quotes.dart';

import '../../helper/ledger_configuration_override.dart';

const _target = (
  mode: InvestmentFormMode.holding,
  platformId: null,
  productId: null,
  venue: HoldingVenue.exchange,
  activityId: null,
  kind: null,
);

void main() {
  testWidgets('late name lookup preserves a manually entered name', (
    tester,
  ) async {
    final response = Completer<List<int>>();
    final service = MarketDataAppService([
      SecurityProductNames(EastmoneyPrices(getBytes: (_) => response.future)),
    ]);
    await _showForm(tester, service);
    await tester.enterText(_field('产品代码'), '600000');
    await tester.pump();
    await tester.enterText(_field('产品名称'), '用户输入');
    response.complete(
      utf8.encode(
        jsonEncode({
          'data': {'f57': '600000', 'f58': '延迟返回的名称'},
        }),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(_field('产品名称')).controller!.text, '用户输入');
  });

  testWidgets('network failure appears beside name and clears after recovery', (
    tester,
  ) async {
    final service = MarketDataAppService([
      SecurityProductNames(
        EastmoneyPrices(
          getBytes: (uri) async {
            final code = uri.queryParameters['secid']!.split('.').last;
            if (code == '000011') throw const SocketException('Offline');
            return utf8.encode(
              jsonEncode({
                'data': {'f57': code, 'f58': '测试股票'},
              }),
            );
          },
        ),
      ),
    ]);
    await _showForm(tester, service);
    await tester.enterText(_field('产品代码'), '000011');
    await tester.pumpAndSettle();
    final nameRow = find.byWidgetPredicate(
      (widget) => widget is AppPlainTextFormRow && widget.label == '产品名称',
    );
    expect(
      find.descendant(of: nameRow, matching: find.text('网络获取失败')),
      findsOneWidget,
    );
    expect(tester.widget<TextField>(_field('产品名称')).controller!.text, isEmpty);

    await tester.enterText(_field('产品代码'), '600000');
    await tester.pumpAndSettle();
    expect(find.text('网络获取失败'), findsNothing);
    expect(tester.widget<TextField>(_field('产品名称')).controller!.text, '测试股票');

    await tester.enterText(_field('产品代码'), '000011');
    await tester.pumpAndSettle();
    expect(find.text('网络获取失败'), findsOneWidget);
    await tester.enterText(_field('产品名称'), '手填名称');
    await tester.pumpAndSettle();
    expect(find.text('网络获取失败'), findsNothing);
    expect(tester.widget<TextField>(_field('产品名称')).controller!.text, '手填名称');
  });

  for (final sample in [
    (code: '000011', name: '深物业A', secid: '0.000011'),
    (code: '600000', name: '测试股票', secid: '1.600000'),
    (code: '510300', name: '测试沪市ETF', secid: '1.510300'),
    (code: '159915', name: '测试深市ETF', secid: '0.159915'),
  ]) {
    testWidgets('entering ${sample.code} automatically fills product name', (
      tester,
    ) async {
      final requestedSecids = <String>[];
      final service = MarketDataAppService([
        SecurityProductNames(
          EastmoneyPrices(
            getBytes: (uri) async {
              requestedSecids.add(uri.queryParameters['secid']!);
              return utf8.encode(
                jsonEncode({
                  'data': {'f57': sample.code, 'f58': sample.name},
                }),
              );
            },
          ),
        ),
      ]);
      await _showForm(tester, service);
      if (sample.code == '510300' || sample.code == '159915') {
        await tester.tap(find.byTooltip('选择类别'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('基金').last);
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(_field('产品代码'));
      await tester.enterText(_field('产品代码'), sample.code);
      await tester.pumpAndSettle();
      expect(requestedSecids, [sample.secid]);
      expect(
        tester.widget<TextField>(_field('产品名称')).controller!.text,
        sample.name,
      );
    });
  }
}

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is AppPlainTextFormRow && widget.label == label,
  ),
  matching: find.byType(TextField),
);

Future<void> _showForm(WidgetTester tester, MarketDataAppService service) =>
    tester.pumpWidget(
      ProviderScope(
        overrides: [
          testLedgerConfigurationOverride(),
          marketDataAppServiceProvider.overrideWithValue(service),
          investmentFormViewModelProvider(
            _target,
          ).overrideWith(() => _ReadyForm()),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const InvestmentFormPage(target: _target),
        ),
      ),
    );

class _ReadyForm extends InvestmentFormViewModel {
  _ReadyForm() : super(_target);

  @override
  InvestmentFormState build() => InvestmentFormState(
    loading: false,
    occurredAt: DateTime(2026, 12, 11),
    snapshot: const InvestmentSnapshot(
      platforms: [],
      products: [],
      holdings: [],
      accounts: [],
    ),
  );

  @override
  Future<void> suggestRates(Set<Currency> currencies) async {}
}
