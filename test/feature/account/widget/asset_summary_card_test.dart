import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/application/analytics/asset_view/query/asset_view_read_models.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/feature/account/widget/asset_summary_card.dart';

void main() {
  testWidgets('missing FX prevents partial totals and breakdowns', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(MissingAssetQuotes({Currency.eur}, baseCurrency: Currency.usd)),
    );

    expect(find.text('净资产估值（USD）'), findsOneWidget);
    expect(find.text('缺少 EUR→USD 汇率'), findsOneWidget);
    expect(find.byKey(const ValueKey('asset-balance-legend')), findsNothing);
    expect(
      find.byKey(const ValueKey('liability-balance-legend')),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byType(AssetSummaryCard),
        matching: find.byWidgetPredicate(
          (widget) => widget is CustomPaint && widget.painter != null,
        ),
      ),
      findsNothing,
    );
    expect(find.textContaining('较上月'), findsNothing);
  });

  testWidgets('balance hiding also hides missing quote details', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        MissingAssetQuotes({Currency.eur}, baseCurrency: Currency.usd),
        hideBalances: true,
      ),
    );

    expect(find.text('净资产估值（USD）'), findsOneWidget);
    expect(find.text('****'), findsOneWidget);
    expect(find.text('缺少 EUR→USD 汇率'), findsNothing);
  });

  testWidgets(
    'valuation uses the base currency and has no monthly comparison',
    (tester) async {
      await tester.pumpWidget(
        _app(
          const AssetViewValuation(
            baseCurrency: Currency.usd,
            assets: Money(minorUnits: 12345, currency: Currency.usd),
            liabilities: Money(minorUnits: 2345, currency: Currency.usd),
          ),
        ),
      );

      expect(find.text('净资产估值（USD）'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('asset-balance-legend')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('liability-balance-legend')),
        findsOneWidget,
      );
      expect(find.textContaining('较上月'), findsNothing);
    },
  );
}

Widget _app(AssetViewStatistics statistics, {bool hideBalances = false}) =>
    MaterialApp(
      theme: SmartFlowTheme.light(),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 360,
            child: AssetSummaryCard(
              statistics: statistics,
              hideBalances: hideBalances,
            ),
          ),
        ),
      ),
    );
