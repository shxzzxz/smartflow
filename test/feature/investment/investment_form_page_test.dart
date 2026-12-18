import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smartflow/app/financial_data_providers.dart';
import 'package:smartflow/app/investment_providers.dart';
import 'package:smartflow/application/investment/investment_api.dart';
import 'package:smartflow/application/shared/financial_data/exchange_rate_app_service.dart';
import 'package:smartflow/application/shared/financial_data/market_data_app_service.dart';
import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/investment/page/investment_form_page.dart';
import 'package:smartflow/feature/investment/page/holding_detail_page.dart';
import 'package:smartflow/feature/investment/view_model/investment_form_view_model.dart';
import 'package:smartflow/feature/shared/widget/account/account_picker_sheet.dart';
import 'package:smartflow/infrastructure/database/database_provider.dart';
import 'package:smartflow/infrastructure/investment/drift_investment_repository.dart';
import '../../helper/book_selection_override.dart';
import '../../helper/ledger_configuration_override.dart';
import '../../helper/test_app_database.dart';

InvestmentFormTarget target(
  InvestmentFormMode mode, {
  String? platform,
  String? product,
  String? activity,
  InvestmentActivityKind? kind,
}) => (
  mode: mode,
  platformId: platform,
  productId: product,
  venue: HoldingVenue.exchange,
  activityId: activity,
  kind: kind,
);

void main() {
  testWidgets(
    'small screen supports platform, zero opening, buy, sell and correction offline',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 720));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final container = ProviderContainer(
        overrides: [
          testAppDatabaseOverride(),
          testLedgerConfigurationOverride(),
          bookSelectionTestOverride,
          bookListTestOverride,
          marketDataAppServiceProvider.overrideWith(
            (ref) => MarketDataAppService([]),
          ),
          exchangeRateAppServiceProvider.overrideWith(
            (ref) => ExchangeRateAppService(_Rates(), (_) async => {}),
          ),
        ],
      );
      addTearDown(container.dispose);
      final db = container.read(appDatabaseProvider);
      final repository = DriftInvestmentRepository(db);
      Future<void> show(InvestmentFormTarget form) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              key: ValueKey(form),
              theme: SmartFlowTheme.light(),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.4)),
                child: child!,
              ),
              routes: {'/': (_) => const Scaffold()},
              onGenerateInitialRoutes: (_) => [
                MaterialPageRoute<void>(builder: (_) => const Scaffold()),
                MaterialPageRoute<void>(
                  builder: (_) => InvestmentFormPage(target: form),
                ),
              ],
            ),
          ),
        );
        await tester.runAsync(
          () => container
              .read(investmentFormViewModelProvider(form).notifier)
              .initialize(),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      Future<void> fill(String label, String value) async {
        final row = find.byWidgetPredicate(
          (w) => w is AppPlainTextFormRow && w.label.startsWith(label),
        );
        final field = find.descendant(
          of: row,
          matching: find.byType(TextField),
        );
        await tester.ensureVisible(field);
        await tester.enterText(field, value);
        await tester.pump();
      }

      Future<void> save(InvestmentFormTarget form) async {
        final button = find.widgetWithText(AppHeaderTextButton, '保存');
        await tester.ensureVisible(button);
        await tester.runAsync(() => tester.tap(button));
        await tester.pump();
        if (find.byType(SfDialog).evaluate().isNotEmpty) {
          await tester.runAsync(
            () => tester.tap(
              find.descendant(
                of: find.byType(SfDialog),
                matching: find.text('确认'),
              ),
            ),
          );
          await tester.pump();
        }
        await tester.runAsync(() async {
          for (
            var i = 0;
            i < 100 &&
                container
                    .read(investmentFormViewModelProvider(form))
                    .submitting;
            i++
          ) {
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        });
        await tester.pumpAndSettle();
        expect(
          container.read(investmentFormViewModelProvider(form)).error,
          isNull,
        );
        expect(tester.takeException(), isNull);
      }

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      var form = target(InvestmentFormMode.platform);
      await show(form);
      await fill('平台名称', '离线券商');
      await fill('CNY', '2000');
      await save(form);
      var snapshot = await tester.runAsync(repository.snapshot);
      expect(snapshot!.accounts, hasLength(3));
      final platform = snapshot.platforms.single.id;
      form = target(InvestmentFormMode.holding);
      await show(form);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is AppPlainSelectMenuFormRow<String> &&
              widget.label == '产品',
        ),
        findsOneWidget,
      );
      expect(find.text('已有产品'), findsNothing);
      expect(find.text('市场'), findsNothing);
      expect(find.text('柜台'), findsNothing);
      expect(find.text('备注'), findsNothing);
      expect(find.text('请选择交易平台'), findsOneWidget);
      await tester.runAsync(
        () => tester.tap(find.widgetWithText(AppHeaderTextButton, '保存')),
      );
      await tester.pumpAndSettle();
      expect(find.text('请选择可用的交易平台。'), findsOneWidget);
      snapshot = await tester.runAsync(repository.snapshot);
      expect(snapshot!.holdings, isEmpty);
      await tester.tap(find.byTooltip('选择交易平台'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('离线券商'));
      await tester.pumpAndSettle();
      await fill('产品代码', '600000');
      await fill('产品名称', '手填股票');
      await fill('数量', '0');
      await save(form);
      snapshot = await tester.runAsync(repository.snapshot);
      expect(snapshot!.holdings.single.key.platformId, platform);
      final product = snapshot.products.single.id;
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      form = target(
        InvestmentFormMode.activity,
        platform: platform,
        product: product,
        kind: InvestmentActivityKind.buy,
      );
      await show(form);
      final settlementRow = find.byWidgetPredicate(
        (w) => w is AppPlainSelectFormRow<String> && w.label == '结算账户',
      );
      await tester.ensureVisible(settlementRow);
      await tester.tap(settlementRow);
      await tester.pumpAndSettle();
      expect(find.byType(AccountPickerSheet), findsOneWidget);
      final external = container
          .read(investmentFormViewModelProvider(form))
          .accounts
          .singleWhere((a) => a.balance.currency == Currency.hkd);
      await tester.tap(find.text(external.name));
      await tester.pumpAndSettle();
      expect(find.text('外部实际本金'), findsOneWidget);
      await tester.ensureVisible(settlementRow);
      await tester.tap(settlementRow);
      await tester.pumpAndSettle();
      await tester.tap(find.text('平台 CNY 投资账户').last);
      await tester.pumpAndSettle();
      expect(find.text('外部实际本金'), findsNothing);
      await fill('数量', '100');
      await fill('成交总额', '1000');
      await fill('费用', '5');
      await save(form);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(seconds: 1)),
      );
      form = target(
        InvestmentFormMode.activity,
        platform: platform,
        product: product,
        kind: InvestmentActivityKind.sell,
      );
      await show(form);
      await fill('数量', '40');
      await fill('成交总额', '520');
      await fill('费用', '2');
      await save(form);
      final facts = await tester.runAsync(
        () => repository.activities((
          platformId: platform,
          productId: product,
          venue: HoldingVenue.exchange,
        )),
      );
      final buy = facts!.singleWhere(
        (a) => a.kind == InvestmentActivityKind.buy,
      );
      form = target(InvestmentFormMode.activity, activity: buy.id);
      await show(form);
      await fill('成交总额', '1100');
      await save(form);
      final portfolio = await tester.runAsync(
        () => container.read(investmentPortfolioQueryServiceProvider).read(),
      );
      expect(
        portfolio!.cashByAccount.values
            .singleWhere((m) => m.currency == Currency.cny)
            .minorUnits,
        141300,
      );
      expect(portfolio.holdings.single.holding.cost, 66000);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: SmartFlowTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(1.8)),
              child: child!,
            ),
            home: HoldingDetailPage(
              holdingKey: portfolio.holdings.single.holding.key,
            ),
          ),
        ),
      );
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}

class _Rates implements ExchangeQuoteStore {
  @override
  Future<ExchangeQuoteSnapshot> read() async =>
      (checkedAt: null, quotes: <Currency, ExchangeQuote>{});
  @override
  Stream<ExchangeQuoteSnapshot> watch() =>
      Stream.value((checkedAt: null, quotes: <Currency, ExchangeQuote>{}));
  @override
  Future<void> merge(List<ExchangeQuote> quotes, DateTime checkedAt) async {}
}
