import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/feature/credit/page/bill_detail_page.dart';
import 'package:smartflow/feature/credit/view_model/bill_detail_view_model.dart';

void main() {
  testWidgets('shows all bill actions for a settled empty bill', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final detail = BillDetailReadModel(
      summary: BillSummaryReadModel(
        id: 'bill',
        accountId: 'account',
        period: BillPeriod(year: 2026, month: 7),
        status: BillStatus.settled,
        expectedPrincipal: Money(minorUnits: 0, currency: Currency.cny),
        expectedInterest: Money(minorUnits: 0, currency: Currency.cny),
        expectedFee: Money(minorUnits: 0, currency: Currency.cny),
        pendingPrincipal: Money(minorUnits: 0, currency: Currency.cny),
        itemCount: 0,
        overdueItemCount: 0,
      ),
      items: const [],
      repayments: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          billDetailViewModelProvider(
            'bill',
          ).overrideWith(() => _FixedBillDetailViewModel(detail)),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const BillDetailPage(billId: 'bill'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppSummaryCard), findsOneWidget);
    final settledStatus = tester.widget<Text>(find.text('已了结'));
    final successColor = SmartFlowTheme.light()
        .extension<AppThemeExtension>()!
        .success;
    expect(settledStatus.style?.color, successColor);
    expect(find.text('还款'), findsOneWidget);
    expect(find.text('账单分期'), findsOneWidget);
    expect(find.text('刷新'), findsOneWidget);
  });

  testWidgets('shows installment contract name and current period', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final detail = BillDetailReadModel(
      summary: BillSummaryReadModel(
        id: 'bill',
        accountId: 'account',
        period: BillPeriod(year: 2026, month: 7),
        status: BillStatus.billed,
        expectedPrincipal: const Money(
          minorUnits: 1000,
          currency: Currency.cny,
        ),
        expectedInterest: Money.zero(Currency.cny),
        expectedFee: Money.zero(Currency.cny),
        pendingPrincipal: const Money(minorUnits: 1000, currency: Currency.cny),
        itemCount: 1,
        overdueItemCount: 0,
      ),
      items: [
        BillItemReadModel(
          id: 'item',
          itemType: BillItemType.installment,
          status: BillItemStatus.pending,
          repaymentDate: DateTime(2026, 7, 20),
          expectedPrincipal: const Money(
            minorUnits: 1000,
            currency: Currency.cny,
          ),
          expectedInterest: Money.zero(Currency.cny),
          expectedFee: Money.zero(Currency.cny),
          allocated: const RepaymentAmountDto(
            principal: Money(minorUnits: 0, currency: Currency.cny),
            interest: Money(minorUnits: 0, currency: Currency.cny),
            fee: Money(minorUnits: 0, currency: Currency.cny),
            discount: Money(minorUnits: 0, currency: Currency.cny),
          ),
          isOverdue: false,
          installmentType: InstallmentType.disbursement,
          contractId: 'contract',
          scheduleId: 'schedule',
          contractName: '借呗',
          periodNo: 3,
        ),
      ],
      repayments: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          billDetailViewModelProvider(
            'bill',
          ).overrideWith(() => _FixedBillDetailViewModel(detail)),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const BillDetailPage(billId: 'bill'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('借呗 第3期'), findsOneWidget);
    expect(find.text('贷款分期'), findsOneWidget);
  });

  testWidgets('shows repayment date breakdown total and swipe actions', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final detail = BillDetailReadModel(
      summary: BillSummaryReadModel(
        id: 'bill',
        accountId: 'account',
        period: BillPeriod(year: 2026, month: 7),
        status: BillStatus.billed,
        expectedPrincipal: const Money(minorUnits: 200, currency: Currency.cny),
        expectedInterest: const Money(minorUnits: 200, currency: Currency.cny),
        expectedFee: const Money(minorUnits: 200, currency: Currency.cny),
        pendingPrincipal: Money.zero(Currency.cny),
        itemCount: 1,
        overdueItemCount: 0,
      ),
      items: const [],
      repayments: [
        BillRepaymentReadModel(
          id: 'repayment-id-should-not-show',
          repaymentType: RepaymentType.bill,
          allocated: const RepaymentAmountDto(
            principal: Money(minorUnits: 200, currency: Currency.cny),
            interest: Money(minorUnits: 200, currency: Currency.cny),
            fee: Money(minorUnits: 200, currency: Currency.cny),
            discount: Money(minorUnits: 0, currency: Currency.cny),
          ),
          displayTime: DateTime(2026, 7, 17),
          transactionId: 'transaction-id-should-not-show',
          paidFromAccountId: 'account-id-should-not-show',
        ),
      ],
    );

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const BillDetailPage(billId: 'bill'),
        ),
        GoRoute(
          path: '/repayments/:id/edit',
          builder: (_, state) =>
              Scaffold(body: Text('编辑还款 ${state.pathParameters['id']}')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          billDetailViewModelProvider(
            'bill',
          ).overrideWith(() => _FixedBillDetailViewModel(detail)),
        ],
        child: MaterialApp.router(
          theme: SmartFlowTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('还款日 2026-07-17'), findsOneWidget);
    expect(find.text('本 2.00 息 2.00 费 2.00'), findsOneWidget);
    expect(find.text('账单总额'), findsOneWidget);
    expect(find.text('待还金额'), findsOneWidget);
    expect(find.text('6.00'), findsNWidgets(2));
    expect(find.textContaining('should-not-show'), findsNothing);
    final row = find.byType(AppSwipeAction);
    await tester.ensureVisible(row);
    final width = tester.getSize(row).width;
    await tester.drag(row, Offset(width * .35, 0));
    await tester.pumpAndSettle();
    expect(find.text('编辑还款 repayment-id-should-not-show'), findsOneWidget);
    router.pop();
    await tester.pumpAndSettle();

    await tester.drag(row, Offset(width * .6, 0));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AlertDialog, '删除还款记录'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    expect(row, findsOneWidget);
  });

  testWidgets('shows bill window dates and edit action for a credit bill', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final detail = BillDetailReadModel(
      summary: BillSummaryReadModel(
        id: 'bill',
        accountId: 'account',
        period: BillPeriod(year: 2026, month: 7),
        status: BillStatus.open,
        expectedPrincipal: Money(minorUnits: 0, currency: Currency.cny),
        expectedInterest: Money(minorUnits: 0, currency: Currency.cny),
        expectedFee: Money(minorUnits: 0, currency: Currency.cny),
        pendingPrincipal: Money(minorUnits: 0, currency: Currency.cny),
        itemCount: 0,
        overdueItemCount: 0,
        windowStartDate: DateTime(2026, 6, 5),
        windowBillingDate: DateTime(2026, 7, 5),
        windowRepaymentDate: DateTime(2026, 7, 25),
      ),
      items: const [],
      repayments: const [],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          billDetailViewModelProvider(
            'bill',
          ).overrideWith(() => _FixedBillDetailViewModel(detail)),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const BillDetailPage(billId: 'bill'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('起始日 2026-06-05'), findsOneWidget);
    expect(find.textContaining('结束日 2026-07-04'), findsOneWidget);
    expect(find.textContaining('出账日'), findsNothing);
    expect(find.textContaining('还款日'), findsNothing);
    expect(
      find.widgetWithIcon(IconButton, RemixIcons.edit_2_line),
      findsOneWidget,
    );
    expect(
      find.widgetWithIcon(IconButton, RemixIcons.delete_bin_line),
      findsOneWidget,
    );
  });

  testWidgets('disables delete bill when the bill has repayment records', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(480, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final detail = BillDetailReadModel(
      summary: BillSummaryReadModel(
        id: 'bill',
        accountId: 'account',
        period: BillPeriod(year: 2026, month: 7),
        status: BillStatus.billed,
        expectedPrincipal: Money(minorUnits: 0, currency: Currency.cny),
        expectedInterest: Money(minorUnits: 0, currency: Currency.cny),
        expectedFee: Money(minorUnits: 0, currency: Currency.cny),
        pendingPrincipal: Money(minorUnits: 0, currency: Currency.cny),
        itemCount: 0,
        overdueItemCount: 0,
        windowStartDate: DateTime(2026, 6, 5),
        windowBillingDate: DateTime(2026, 7, 5),
        windowRepaymentDate: DateTime(2026, 7, 25),
      ),
      items: const [],
      repayments: [
        BillRepaymentReadModel(
          id: 'repayment-id',
          repaymentType: RepaymentType.bill,
          allocated: const RepaymentAmountDto(
            principal: Money(minorUnits: 1, currency: Currency.cny),
            interest: Money(minorUnits: 0, currency: Currency.cny),
            fee: Money(minorUnits: 0, currency: Currency.cny),
            discount: Money(minorUnits: 0, currency: Currency.cny),
          ),
          displayTime: DateTime(2026, 7, 17),
          transactionId: 'transaction-id',
          paidFromAccountId: 'account-id',
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          billDetailViewModelProvider(
            'bill',
          ).overrideWith(() => _FixedBillDetailViewModel(detail)),
        ],
        child: MaterialApp(
          theme: SmartFlowTheme.light(),
          home: const BillDetailPage(billId: 'bill'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final deleteButton = tester.widget<IconButton>(
      find.widgetWithIcon(IconButton, RemixIcons.delete_bin_line),
    );
    expect(deleteButton.onPressed, isNull);
    expect(
      find.widgetWithIcon(IconButton, RemixIcons.edit_2_line),
      findsOneWidget,
    );
  });
}

class _FixedBillDetailViewModel extends BillDetailViewModel {
  _FixedBillDetailViewModel(this.detail);

  final BillDetailReadModel detail;

  @override
  Future<BillDetailReadModel?> build(String billId) async => detail;
}
