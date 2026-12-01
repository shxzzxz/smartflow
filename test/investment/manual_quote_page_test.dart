import 'dart:async';
import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/app_detail_summary_card.dart';
import 'package:smartflow/design_system/widget/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/app_swipe_action.dart';
import 'package:smartflow/application/investment/quote_query.dart';
import 'package:smartflow/application/investment/product_names.dart';
import 'package:smartflow/feature/investment/investment_view_model.dart';
import 'package:smartflow/feature/investment/investment_page.dart';
import 'package:smartflow/feature/investment/investment_activity_form_page.dart';
import 'package:smartflow/feature/investment/investment_detail_widgets.dart';

class _Source implements TradeSource {
  int calls = 0;
  @override
  String get name => '测试来源';
  @override
  String get limitGroup => name;
  @override
  int get batchSize => 50;
  @override
  Future<Map<QuoteInstrument, LastTrade>> latestTrades(
    List<QuoteInstrument> keys,
  ) async {
    calls++;
    return {
      for (final k in keys)
        k: (price: Decimal.fromInt(12), tradedAt: DateTime.utc(2025, 6, 3, 2)),
    };
  }
}

void main() {
  testWidgets(
    'obtain once per account visit, reuse cached prices, refresh on tap, never poll',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final source = _Source();
      final productEdits = <String>[];
      final removals = <String>[];
      var activityReads = 0;
      var now = DateTime.utc(2025, 6, 3, 2);
      final page = ValueNotifier<String?>('a');
      addTearDown(page.dispose);
      final events = <InvestmentEvent>[
        (
          id: 'e',
          book: 'b',
          product: 'p',
          venue: InvestmentVenue.mainland,
          kind: InvestmentKind.opening,
          time: DateTime(2025),
          quantity: 100000000,
          amount: 100000,
          fee: 0,
          note: null,
        ),
      ];
      final InvestmentAccountData data = (
        name: '投资账户',
        archived: false,
        balance: 100000,
        portfolio: InvestmentPortfolio.replay(events),
        products: {'p': (id: 'p', name: '股票', code: '000001', market: 'sz')},
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investmentActionsProvider.overrideWith(
              (ref) => _Actions(ref, productEdits, removals),
            ),
            holdingActivitiesProvider.overrideWith((ref, scope) {
              expect(scope.holding, (
                product: 'p',
                venue: InvestmentVenue.mainland,
              ));
              activityReads++;
              return Stream.value(events);
            }),
            investmentAccountProvider.overrideWith(
              (ref, id) => Stream.value(data),
            ),
            quoteQueryProvider.overrideWithValue(
              QuoteQuery([source], now: () => now, spacing: Duration.zero),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: ValueListenableBuilder<String?>(
              valueListenable: page,
              builder: (_, id, _) =>
                  id == null ? const SizedBox() : InvestmentPage(accountId: id),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(source.calls, 1);
      expect(find.text('账面金额'), findsNothing);
      expect(find.text('参考市值（含现金）'), findsNothing);
      expect(find.text('记录活动'), findsNothing);
      expect(find.text('投资活动'), findsNothing);
      expect(find.textContaining('期初持仓'), findsNothing);
      expect(find.byTooltip('删除活动'), findsNothing);
      expect(activityReads, 0);
      await tester.tap(find.widgetWithText(InvestmentHoldingRow, '股票'));
      await tester.pumpAndSettle();
      expect(find.text('投资动态'), findsOneWidget);
      final card = tester.widget<AppDetailSummaryCard>(
        find.byType(AppDetailSummaryCard),
      );
      expect(card.mainItems.map((i) => (i.label, i.value)), [
        ('当前市值', '¥1200.00'),
        ('当前价格', '¥12'),
        ('持有收益', '¥200.00'),
        ('持仓成本', '¥1000.00'),
        ('成本价', '¥10'),
        ('持有数量', '100 股'),
      ]);
      expect(card.supportingItems.map((i) => (i.label, i.value)), [
        ('产品代码', '000001'),
        ('报价来源', '测试来源 · 最新价'),
        ('报价时间', '2025-06-03 10:00'),
      ]);
      expect(activityReads, 1);
      expect(source.calls, 1);
      await tester.tap(find.textContaining('期初持仓'));
      await tester.pumpAndSettle();
      expect(find.text('期初持仓'), findsOneWidget);
      expect(_field('产品代码'), findsNothing);
      expect(find.text('活动类型'), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(AppSwipeAction), const Offset(260, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(removals, isEmpty);
      await tester.drag(find.byType(AppSwipeAction), const Offset(260, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TextButton, '删除'));
      await tester.pumpAndSettle();
      expect(removals, ['a:e']);
      await tester.tap(find.byTooltip('编辑产品资料'));
      await tester.pumpAndSettle();
      await tester.enterText(_field('产品名称'), '不保存');
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      expect(productEdits, isEmpty);
      await tester.tap(find.byTooltip('编辑产品资料'));
      await tester.pumpAndSettle();
      await tester.enterText(_field('产品名称'), '新名称');
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(productEdits, ['a:p:新名称:000001']);
      await tester.tap(find.text('卖出'));
      await tester.pumpAndSettle();
      expect(find.text('卖出'), findsOneWidget);
      expect(_field('产品代码'), findsNothing);
      expect(_field('股数'), findsOneWidget);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('返回'));
      await tester.pumpAndSettle();
      page.value = null;
      await tester.pumpAndSettle();
      now = now.add(const Duration(seconds: 20));
      page.value = 'a';
      await tester.pumpAndSettle();
      expect(source.calls, 1);
      await tester.tap(find.byTooltip('刷新报价'));
      await tester.pumpAndSettle();
      expect(source.calls, 2);
      expect(find.textContaining('1200.00'), findsWidgets);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(minutes: 5));
      now = now.add(const Duration(minutes: 5));
      expect(source.calls, 2);
      page.value = 'b';
      await tester.pumpAndSettle();
      expect(source.calls, 3);
    },
  );

  testWidgets(
    'archived unpriced holdings keep their cost and history without write actions',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final events = <InvestmentEvent>[
        (
          id: 'e',
          book: 'b',
          product: 'p',
          venue: InvestmentVenue.usa,
          kind: InvestmentKind.opening,
          time: DateTime(2025),
          quantity: 1000000,
          amount: 10000,
          fee: 0,
          note: null,
        ),
      ];
      final InvestmentAccountData data = (
        name: '美股账户',
        archived: true,
        balance: 12500,
        portfolio: InvestmentPortfolio.replay(events),
        products: {'p': (id: 'p', name: '测试股票', code: 'TEST', market: 'us')},
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investmentAccountProvider.overrideWith(
              (ref, id) => Stream.value(data),
            ),
            holdingActivitiesProvider.overrideWith(
              (ref, scope) => Stream.value(events),
            ),
            quoteQueryProvider.overrideWithValue(QuoteQuery([])),
          ],
          child: MaterialApp(
            theme: AppTheme.dark(),
            home: const InvestmentPage(accountId: 'a'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('暂无报价'), findsOneWidget);
      expect(find.text('现金 ¥25.00'), findsNothing);
      expect(find.text('记录活动'), findsNothing);
      expect(find.byTooltip('删除活动'), findsNothing);
      await tester.tap(find.widgetWithText(InvestmentHoldingRow, '测试股票'));
      await tester.pumpAndSettle();
      expect(find.text('暂无报价'), findsOneWidget);
      final card = tester.widget<AppDetailSummaryCard>(
        find.byType(AppDetailSummaryCard),
      );
      expect(card.mainItems.map((i) => i.value), [
        '—',
        '暂无报价',
        '—',
        '¥100.00',
        '¥100',
        '1 股',
      ]);
      expect(find.text('¥100.00'), findsWidgets);
      expect(find.textContaining('期初持仓'), findsOneWidget);
      expect(find.text('卖出'), findsNothing);
      expect(find.byType(AppSwipeAction), findsNothing);
      expect(find.byTooltip('编辑产品资料'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'new holding looks up the product once and preserves a manual name',
    (tester) async {
      final names = _Names();
      final InvestmentAccountData data = (
        name: '投资账户',
        archived: false,
        balance: 0,
        portfolio: InvestmentPortfolio.replay([]),
        products: {},
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investmentAccountProvider.overrideWith(
              (ref, id) => Stream.value(data),
            ),
            productNamesProvider.overrideWithValue(names),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const NewHoldingPage(account: 'a'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('新增持仓'), findsOneWidget);
      await tester.tap(find.text('场外基金'));
      await tester.pumpAndSettle();
      expect(find.text('期初持仓'), findsOneWidget);
      expect(find.text('申购'), findsNothing);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(find.text('请填写产品代码'), findsOneWidget);
      await tester.ensureVisible(_field('产品代码'));
      await tester.enterText(_field('产品代码'), '000001');
      await tester.pump(const Duration(milliseconds: 410));
      expect(names.codes, ['000001']);
      await tester.enterText(_field('产品名称'), '手填名称');
      names.reply.complete('上游名称');
      await tester.pump();
      expect(find.text('手填名称'), findsOneWidget);
    },
  );
}

Finder _field(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (widget) => widget is AppPlainTextFormRow && widget.label == label,
  ),
  matching: find.byType(TextField),
);

class _Actions extends InvestmentActions {
  _Actions(super.ref, this.edits, this.removals);
  final List<String> edits;
  final List<String> removals;
  @override
  Future<void> remove(String account, InvestmentEvent e) async =>
      removals.add('$account:${e.id}');
  @override
  Future<void> editProduct(
    String account,
    InvestmentProduct old,
    String name,
    String code,
  ) async => edits.add('$account:${old.id}:$name:$code');
}

class _Names implements ProductNames {
  final codes = <String>[];
  final reply = Completer<String?>();
  @override
  Future<String?> lookupProductName(InvestmentVenue venue, String code) {
    codes.add(code);
    return reply.future;
  }
}
