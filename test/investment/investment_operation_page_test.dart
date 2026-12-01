import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/application/investment/quote_query.dart';
import 'package:smartflow/design_system/theme/app_theme.dart';
import 'package:smartflow/design_system/widget/app_page_header.dart';
import 'package:smartflow/design_system/widget/app_plain_form_field.dart';
import 'package:smartflow/feature/investment/holding_detail_page.dart';
import 'package:smartflow/feature/investment/investment_view_model.dart';

void main() {
  for (final (venue, buy, sell) in [
    (InvestmentVenue.mainland, '买入', '卖出'),
    (InvestmentVenue.exchange, '买入', '卖出'),
    (InvestmentVenue.fund, '申购', '赎回'),
  ]) {
    testWidgets('${venue.label}：操作、表单和动态沿用同一持仓', (tester) async {
      const product = (
        id: 'lof',
        name: '同一只基金',
        code: '161001',
        market: 'fund',
      );
      final events = <InvestmentEvent>[
        for (final v in [
          InvestmentVenue.exchange,
          InvestmentVenue.fund,
          InvestmentVenue.mainland,
        ])
          (
            id: v.name,
            product: product.id,
            venue: v,
            kind: InvestmentKind.buy,
            book: 'original-book',
            time: DateTime(2025, 1, 2),
            quantity: 1500000,
            amount: 300,
            fee: 10,
            note: null,
          ),
      ];
      final event = events.singleWhere((e) => e.venue == venue);
      final InvestmentAccountData data = (
        name: '投资账户',
        archived: false,
        balance: 10000,
        products: {product.id: product},
        portfolio: InvestmentPortfolio.replay(events),
      );
      final store = _CaptureSave();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            investmentServiceProvider.overrideWithValue(store),
            quoteQueryProvider.overrideWithValue(QuoteQuery([])),
            investmentAccountProvider.overrideWith(
              (ref, account) => Stream.value(data),
            ),
            holdingActivitiesProvider.overrideWith(
              (ref, scope) => Stream.value([event]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: HoldingDetailPage(
              account: 'account-a',
              holding: (product: product.id, venue: venue),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Finder field(String label) => find.byWidgetPredicate(
        (w) => w is AppPlainTextFormRow && w.label == label,
      );
      expect(find.text('投资利息'), findsNothing);
      expect(find.text('补扣红利税'), findsNothing);
      await tester.ensureVisible(find.text('税费'));
      await tester.tap(find.text('税费'));
      await tester.pumpAndSettle();
      expect(find.text('扣款时间'), findsOneWidget);
      expect(field('扣款金额'), findsOneWidget);
      expect(field('备注'), findsOneWidget);
      expect(field(venue.quantityLabel), findsNothing);
      expect(field('成交总额'), findsNothing);
      await tester.tap(find.text('取消'));
      await tester.pumpAndSettle();
      for (final label in ['送转股', '配股']) {
        expect(find.text(label), venue.isFund ? findsNothing : findsOneWidget);
        if (!venue.isFund) {
          await tester.ensureVisible(find.text(label));
          await tester.tap(find.text(label));
          await tester.pumpAndSettle();
          expect(field('到账股数'), label == '送转股' ? findsOneWidget : findsNothing);
          expect(field('成交总额'), label == '配股' ? findsOneWidget : findsNothing);
          expect(field('扣款金额'), findsNothing);
          await tester.tap(find.text('取消'));
          await tester.pumpAndSettle();
        }
      }
      for (final operation in [buy, sell, '分红']) {
        await tester.ensureVisible(find.text(operation));
        await tester.tap(find.text(operation));
        await tester.pumpAndSettle();
        expect(
          find.widgetWithText(
            AppPageHeader,
            operation == '分红' ? '现金分红' : operation,
          ),
          findsOneWidget,
        );
        expect(field('产品名称'), findsNothing);
        expect(field('产品代码'), findsNothing);
        expect(find.text('产品类别'), findsNothing);
        expect(find.text('活动类型'), findsNothing);
        final trade = operation == buy || operation == sell;
        expect(find.text('成交口径'), findsNothing);
        expect(field('成交总额'), trade ? findsOneWidget : findsNothing);
        expect(field('成交单价'), trade ? findsOneWidget : findsNothing);
        expect(
          field(venue.quantityLabel),
          trade ? findsOneWidget : findsNothing,
        );
        if (!trade) {
          await tester.enterText(
            find.descendant(
              of: field('税前分红'),
              matching: find.byType(TextField),
            ),
            '100',
          );
          await tester.enterText(
            find.descendant(of: field('税费'), matching: find.byType(TextField)),
            '10',
          );
          await tester.pump();
          expect(find.text('净到账额 ¥90.00'), findsOneWidget);
        }
        await tester.tap(find.text('取消'));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(find.text('$buy · 2025-01-02'));
      await tester.tap(find.text('$buy · 2025-01-02'));
      await tester.pumpAndSettle();
      expect(find.text('计算值 2'), findsOneWidget);
      await tester.enterText(
        find.descendant(
          of: field(venue.quantityLabel),
          matching: find.byType(TextField),
        ),
        '',
      );
      await tester.enterText(
        find.descendant(of: field('成交单价'), matching: find.byType(TextField)),
        '1.2',
      );
      await tester.pump();
      expect(find.text('计算值 2.5'), findsOneWidget);
      await tester.tap(find.text('保存'));
      await tester.pumpAndSettle();
      expect(store.account, 'account-a');
      expect(store.product, product);
      expect(store.original, event);
      expect(store.updated, (
        id: event.id,
        product: product.id,
        venue: venue,
        kind: InvestmentKind.buy,
        book: event.book,
        time: event.time,
        quantity: 2500000,
        amount: event.amount,
        fee: event.fee,
        note: null,
      ));
    });
  }
}

class _CaptureSave extends Fake implements InvestmentService {
  String? account;
  InvestmentProduct? product;
  InvestmentEvent? original;
  InvestmentEvent? updated;

  @override
  Future<void> save(
    String account,
    InvestmentProduct product,
    InvestmentEvent event, {
    InvestmentEvent? previous,
  }) async {
    this.account = account;
    this.product = product;
    updated = event;
    original = previous;
  }
}
