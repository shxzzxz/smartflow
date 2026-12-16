import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/investment/investment_api.dart';
import 'package:smartflow/application/shared/financial_data/security_data.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/shared/widget/finance/adaptive_money_text.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/feature/investment/widget/investment_platform_card.dart';

const holdingKey = (
  platformId: 'p',
  productId: 'stock',
  venue: HoldingVenue.exchange,
);

ValuedHolding holding({
  bool missingQuote = false,
  bool historical = false,
  bool missingTime = false,
}) => ValuedHolding(
  holding: HoldingState(
    holdingKey,
    quantity: historical ? 0 : 100000000,
    cost: historical ? 0 : 100000,
  ),
  product: const InvestmentProduct(
    id: 'stock',
    code: '600000',
    name: '测试股票',
    currency: Currency.cny,
    kind: InvestmentProductKind.stock,
  ),
  archived: false,
  quote: missingQuote || historical
      ? null
      : InvestmentQuote((
          price: Decimal.parse('12.345'),
          time: missingTime ? null : DateTime.utc(2026, 12, 10),
          currency: Currency.cny,
          source: DataProvider.eastmoney,
        ), '最新成交价'),
  value: missingQuote
      ? null
      : Money(minorUnits: historical ? 0 : 123450, currency: Currency.cny),
  quoteFailed: missingQuote,
);

void main() {
  testWidgets(
    'valid price without source time remains visible with an explicit time label',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SmartFlowTheme.light(),
          home: Scaffold(
            body: InvestmentPlatformCard(
              platform: const InvestmentPlatformSummary(id: 'p', name: '测试券商'),
              marketValue: null,
              baseCurrency: Currency.cny,
              holdings: [holding(missingTime: true)],
              collapsed: false,
              onToggleCollapsed: () {},
              onHoldingTap: (_) {},
            ),
          ),
        ),
      );
      expect(find.text('12.345'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Tooltip &&
              (widget.message?.contains('来源未提供时间') ?? false),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'platform header toggles holdings and column headings while menu stays independent',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var collapsed = false;
      HoldingKey? selected;
      var commands = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: SmartFlowTheme.light(),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Padding(
                padding: const EdgeInsets.all(20),
                child: InvestmentPlatformCard(
                  platform: const InvestmentPlatformSummary(
                    id: 'p',
                    name: '测试券商',
                  ),
                  marketValue: const Money(
                    minorUnits: 123450,
                    currency: Currency.cny,
                  ),
                  baseCurrency: Currency.cny,
                  holdings: [holding()],
                  collapsed: collapsed,
                  onToggleCollapsed: () =>
                      setState(() => collapsed = !collapsed),
                  onHoldingTap: (key) => selected = key,
                  trailing: AppPopupMenuButton(
                    tooltip: '管理平台',
                    icon: Icons.more_horiz,
                    items: [
                      AppPopupMenuAction(
                        label: '新增持仓',
                        onPressed: () => commands++,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('1234.50 CNY'), findsOneWidget);
      expect(find.text('实时 / 成本'), findsOneWidget);
      expect(find.text('12.345'), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(find.text('100 股'), findsOneWidget);
      // All three values occupy one line; the name column is wider than each numeric column.
      final nameRect = tester.getRect(find.text('测试股票'));
      final priceRect = tester.getRect(find.text('12.345'));
      final valueRect = tester.getRect(find.byType(AdaptiveMoneyText));
      expect(nameRect.top, priceRect.top);
      expect(priceRect.top, valueRect.top);
      expect(nameRect.width, greaterThan(priceRect.width));
      expect(priceRect.width, closeTo(valueRect.width, 0.01));
      await tester.tap(find.text('测试股票'));
      expect(selected, holdingKey);
      await tester.tap(find.text('测试券商'));
      await tester.pumpAndSettle();
      expect(find.text('测试股票'), findsNothing);
      expect(find.text('实时 / 成本'), findsNothing);
      expect(find.text('1234.50 CNY'), findsOneWidget);
      await tester.tap(find.byTooltip('管理平台'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('新增持仓'));
      await tester.pumpAndSettle();
      expect(commands, 1);
      expect(collapsed, isTrue);
      await tester.tap(find.text('测试券商'));
      await tester.pumpAndSettle();
      expect(find.text('测试股票'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'large text keeps missing prices and historical zero positions readable',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: SmartFlowTheme.dark(),
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: InvestmentPlatformCard(
                    platform: const InvestmentPlatformSummary(
                      id: 'p',
                      name: '很长的交易平台名称',
                    ),
                    marketValue: null,
                    baseCurrency: Currency.cny,
                    holdings: [
                      holding(missingQuote: true),
                      holding(historical: true),
                    ],
                    collapsed: false,
                    onToggleCollapsed: () {},
                    onHoldingTap: (_) {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('待估 CNY'), findsOneWidget);
      expect(find.text('待估'), findsNWidgets(2));
      expect(find.text('历史持仓'), findsOneWidget);
      expect(
        tester
            .widget<AdaptiveMoneyText>(find.byType(AdaptiveMoneyText))
            .preciseText,
        '0.00',
      );
      expect(find.text('0 股'), findsOneWidget);
      expect(find.text('—'), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    },
  );
}
