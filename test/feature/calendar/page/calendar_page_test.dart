import 'package:smartflow/core/money/currency.dart';
import '../../../helper/booking_context_fixtures.dart';
import '../../../helper/ledger_configuration_override.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:smartflow/app/provider.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/application/shared/app_settings_store.dart';
import 'package:smartflow/application/transaction_view/transaction_view_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/theme/smart_flow_theme.dart';
import 'package:smartflow/design_system/token/chart.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/feature/calendar/page/calendar_page.dart';
import 'package:smartflow/feature/calendar/page/calendar_bills_page.dart';
import 'package:smartflow/feature/calendar/view_model/calendar_view_model.dart';
import 'package:smartflow/feature/shared/provider/current_date_time_provider.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_row.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';

final _selectedDate = DateTime(2026, 1, 15);
final _visibleMonth = DateTime(2026, 1);

void main() {
  testWidgets('renders the selected day rows under the month grid', (
    tester,
  ) async {
    await _pumpCalendar(
      tester,
      dayTransactions: [
        _businessActivity(_selectedDate.add(const Duration(hours: 9))),
      ],
    );

    expect(find.text('1月15日'), findsOneWidget);
    expect(find.byType(TransactionRow), findsOneWidget);
    expect(find.text('当天暂无交易记录'), findsNothing);
  });

  testWidgets('shows the per-day empty message when the day has no rows', (
    tester,
  ) async {
    await _pumpCalendar(tester, dayTransactions: const []);

    expect(find.text('1月15日'), findsOneWidget);
    expect(find.byType(TransactionRow), findsNothing);
    expect(find.text('当天暂无交易记录'), findsOneWidget);
  });

  testWidgets('drops the net-income metric from the monthly summary', (
    tester,
  ) async {
    await _pumpCalendar(tester, dayTransactions: const []);

    expect(find.text('收入 '), findsOneWidget);
    expect(find.text('支出 '), findsOneWidget);
    expect(find.text('净收入 '), findsNothing);
  });

  testWidgets('shows an outstanding bill item prompt for the selected day', (
    tester,
  ) async {
    await _pumpCalendar(
      tester,
      dayTransactions: const [],
      dueItems: [_dueBillItem()],
    );

    expect(find.text('当日有 1 条账单明细待还'), findsOneWidget);
  });

  testWidgets('opens the selected day outstanding bill items', (tester) async {
    await _pumpCalendar(
      tester,
      dayTransactions: const [],
      dueItems: [_dueBillItem()],
    );

    await tester.tap(find.text('当日有 1 条账单明细待还'));
    await tester.pumpAndSettle();

    expect(find.text('1月15日待还账单'), findsOneWidget);
    expect(find.text('信用卡'), findsOneWidget);
    expect(find.text('消费明细'), findsOneWidget);
    expect(find.text('120.00'), findsOneWidget);
    expect(tester.getRect(find.byType(AppPageHeader)).width, 600);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);
  });

  testWidgets('opens all bills for the visible month from the more menu', (
    tester,
  ) async {
    await _pumpCalendar(
      tester,
      dayTransactions: const [],
      monthlyBills: [
        _monthlyBill('bill-due'),
        _monthlyBill('bill-paid', paid: true),
      ],
    );

    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('查看本月账单'));
    await tester.pumpAndSettle();

    expect(find.text('2026年1月账单'), findsOneWidget);
    expect(find.text('信用卡'), findsNWidgets(2));
    expect(find.text('已出账'), findsOneWidget);
    expect(find.text('已了结'), findsOneWidget);
    expect(tester.getRect(find.byType(AppPageHeader)).width, 600);
    await tester.tap(find.byTooltip('返回'));
    await tester.pumpAndSettle();
    expect(find.byType(CalendarPage), findsOneWidget);
  });

  testWidgets('tints day cells once the heatmap is enabled', (tester) async {
    final store = _InMemoryAppSettingsStore();
    await _pumpCalendar(
      tester,
      dayTransactions: const [],
      settingsStore: store,
    );

    expect(_dayCellColor(tester, '20'), Colors.transparent);

    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('热力图'));
    await tester.pumpAndSettle();

    // 维度选择只在热力图开启后出现，且开启不关闭菜单。
    expect(find.text('热力维度'), findsOneWidget);

    final financeColors = SmartFlowTheme.light().extension<FinanceTheme>()!;
    expect(
      _dayCellColor(tester, '20'),
      financeColors.expense.withValues(alpha: AppHeatScale.maxAlpha),
    );
    // 选中日保留热力底色，选中态由描边表达。
    expect(
      _dayCellColor(tester, '15'),
      financeColors.expense.withValues(
        alpha: AppHeatScale.alphaForIntensity(5000 / 40000),
      ),
    );
    expect(
      _dayCellBorder(tester, '15')?.top,
      BorderSide(color: SmartFlowTheme.light().colorScheme.primary, width: 2),
    );
  });

  testWidgets('persists the heatmap switch and metric', (tester) async {
    final store = _InMemoryAppSettingsStore();
    await _pumpCalendar(
      tester,
      dayTransactions: const [],
      settingsStore: store,
    );

    await tester.tap(find.byTooltip('更多'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('热力图'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('热力维度'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('净收入'));
    await tester.pumpAndSettle();

    final saved = await store.read();
    expect(saved.calendarHeatmapEnabled, true);
    expect(saved.calendarHeatMetric, CalendarHeatMetric.net);
  });

  testWidgets('hides the transaction FAB when the shared setting is disabled', (
    tester,
  ) async {
    await _pumpCalendar(
      tester,
      dayTransactions: const [],
      settingsStore: _InMemoryAppSettingsStore(
        const AppSettings(showAddTransactionFab: false),
      ),
    );

    expect(find.byTooltip('新建记账'), findsNothing);
  });

  testWidgets('loads the next day page when scrolled to the end', (
    tester,
  ) async {
    final service = _FakeBusinessActivityQueryService(
      nextPage: _page([
        _businessActivity(
          _selectedDate.add(const Duration(hours: 1)),
          id: 'older',
        ),
      ]),
    );
    await _pumpCalendar(
      tester,
      transactionService: service,
      dayTransactions: [
        for (var index = 0; index < calendarBusinessActivityPageSize; index++)
          _businessActivity(
            _selectedDate.add(const Duration(hours: 9)),
            id: 'tx-$index',
          ),
      ],
    );

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -8000));
    await tester.pumpAndSettle();

    final paged = service.queries.where((query) => query.before != null);
    expect(paged, isNotEmpty);
    expect(paged.last.occurredFrom, _selectedDate);
    expect(paged.last.occurredUntil, DateTime(2026, 1, 16));
  });
}

Future<void> _pumpCalendar(
  WidgetTester tester, {
  required List<BusinessActivityReadModel> dayTransactions,
  _FakeBusinessActivityQueryService? transactionService,
  AppSettingsStore? settingsStore,
  List<CreditDueCalendarItemReadModel> dueItems = const [],
  List<MonthlyBillSummaryReadModel> monthlyBills = const [],
}) async {
  tester.view.physicalSize = const Size(600, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        testLedgerConfigurationOverride(),
        appSettingsStoreProvider.overrideWithValue(
          settingsStore ?? _InMemoryAppSettingsStore(),
        ),
        currentDateTimeProvider.overrideWith(
          (ref) => _selectedDate.add(const Duration(hours: 9)),
        ),
        businessActivityQueryServiceProvider.overrideWithValue(
          transactionService ?? _FakeBusinessActivityQueryService(),
        ),
        creditAccountQueryServiceProvider.overrideWithValue(
          _FakeCreditAccountQueryService(
            dueItems: dueItems,
            monthlyBills: monthlyBills,
          ),
        ),
        accountQueryServiceProvider.overrideWithValue(
          _FakeAccountQueryService(),
        ),
        calendarBusinessActivitiesProvider(_selectedDate).overrideWith(
          (ref) => Stream.value(
            _page(
              dayTransactions,
              hasMore:
                  dayTransactions.length >= calendarBusinessActivityPageSize,
            ),
          ),
        ),
        calendarCashflowComparisonProvider(
          _visibleMonth,
        ).overrideWith((ref) => Stream.value(_comparison())),
        calendarDailyCashflowSummariesProvider(_visibleMonth).overrideWith(
          (ref) => Stream.value([
            DailyCashflowSummary(
              date: _selectedDate,
              income: const Money(minorUnits: 10000, currency: Currency.cny),
              expense: const Money(minorUnits: 5000, currency: Currency.cny),
            ),
            DailyCashflowSummary(
              date: DateTime(2026, 1, 20),
              income: Money.zero(Currency.cny),
              expense: const Money(minorUnits: 40000, currency: Currency.cny),
            ),
          ]),
        ),
      ],
      child: MaterialApp.router(
        theme: SmartFlowTheme.light(),
        routerConfig: GoRouter(
          initialLocation: '/calendar',
          routes: [
            GoRoute(
              path: '/calendar',
              builder: (context, state) => const CalendarPage(),
            ),
            GoRoute(
              path: '/calendar/bills/month',
              builder: (context, state) => CalendarMonthBillsPage(
                month: DateTime.parse(
                  '${state.uri.queryParameters['month']!}-01',
                ),
              ),
            ),
            GoRoute(
              path: '/calendar/bills/day',
              builder: (context, state) => CalendarDayBillsPage(
                date: DateTime.parse(state.uri.queryParameters['date']!),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

CreditDueCalendarItemReadModel _dueBillItem() {
  return CreditDueCalendarItemReadModel.billItem(
    accountId: 'card',
    billId: 'bill-1',
    billItemId: 'item-1',
    dueDate: _selectedDate,
    itemType: BillItemType.consumption,
    status: BillItemStatus.pending,
    principal: const Money(minorUnits: 12000, currency: Currency.cny),
    interest: Money.zero(Currency.cny),
    fee: Money.zero(Currency.cny),
    pendingTotal: const Money(minorUnits: 12000, currency: Currency.cny),
    isOverdue: false,
  );
}

MonthlyBillSummaryReadModel _monthlyBill(String id, {bool paid = false}) {
  return MonthlyBillSummaryReadModel(
    accountId: 'card',
    billId: id,
    period: BillPeriod(year: 2026, month: 1),
    status: paid ? BillStatus.settled : BillStatus.billed,
    expectedPrincipal: const Money(minorUnits: 12000, currency: Currency.cny),
    expectedInterest: Money.zero(Currency.cny),
    expectedFee: Money.zero(Currency.cny),
    pendingPrincipal: paid
        ? Money.zero(Currency.cny)
        : const Money(minorUnits: 12000, currency: Currency.cny),
    pendingTotal: paid
        ? Money.zero(Currency.cny)
        : const Money(minorUnits: 12000, currency: Currency.cny),
    itemCount: 1,
  );
}

Color? _dayCellColor(WidgetTester tester, String dayLabel) {
  return _dayCellDecoration(tester, dayLabel)?.color;
}

BoxBorder? _dayCellBorder(WidgetTester tester, String dayLabel) {
  return _dayCellDecoration(tester, dayLabel)?.border;
}

BoxDecoration? _dayCellDecoration(WidgetTester tester, String dayLabel) {
  final container = tester.widget<AnimatedContainer>(
    find
        .ancestor(
          of: find.text(dayLabel),
          matching: find.byType(AnimatedContainer),
        )
        .first,
  );
  return container.decoration as BoxDecoration?;
}

TransactionReadModel _item(DateTime occurredAt, {String id = 'tx-1'}) {
  return TransactionReadModel(
    bookingRates: testBookingRates(),
    id: id,
    businessPurpose: BusinessPurpose.dailyIncome,
    occurredAt: occurredAt,
    primaryAmount: const Money(minorUnits: 10000, currency: Currency.cny),
    isExcludedFromStats: false,
    isExcludedFromBudget: false,
    impactsByAccountId: const {},
  );
}

BusinessActivityReadModel _businessActivity(
  DateTime occurredAt, {
  String id = 'tx-1',
}) {
  final transaction = _item(occurredAt, id: id);
  return BusinessActivityReadModel.fromCandidate(
    candidate: BusinessActivityCandidate(
      activityKey: BusinessActivityKey.transactionGroup(id),
      displayTransactionId: id,
      activityAt: transaction.occurredAt,
    ),
    displayTransaction: transaction,
    summary: const LedgerBusinessActivitySummary(),
  );
}

BusinessActivityPage _page(
  List<BusinessActivityReadModel> items, {
  bool hasMore = false,
}) {
  return BusinessActivityPage(items: items, hasMore: hasMore);
}

CashflowComparison _comparison() {
  return const CashflowComparison(
    current: CashflowSummary(
      income: Money(minorUnits: 10000, currency: Currency.cny),
      expense: Money(minorUnits: 0, currency: Currency.cny),
    ),
    previousSamePeriod: CashflowSummary(
      income: Money(minorUnits: 0, currency: Currency.cny),
      expense: Money(minorUnits: 0, currency: Currency.cny),
    ),
    previousFullPeriod: CashflowSummary(
      income: Money(minorUnits: 0, currency: Currency.cny),
      expense: Money(minorUnits: 0, currency: Currency.cny),
    ),
  );
}

class _InMemoryAppSettingsStore implements AppSettingsStore {
  _InMemoryAppSettingsStore([this._settings = const AppSettings()]);

  AppSettings _settings;

  @override
  Future<AppSettings> read() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
  }
}

class _FakeBusinessActivityQueryService
    implements BusinessActivityQueryService {
  _FakeBusinessActivityQueryService({BusinessActivityPage? nextPage})
    : _nextPage = nextPage ?? _page(const []);

  final BusinessActivityPage _nextPage;
  final queries = <BusinessActivityPageQuery>[];

  @override
  Stream<BusinessActivityPage> watchPage(BusinessActivityPageQuery query) {
    queries.add(query);
    return const Stream.empty();
  }

  @override
  Future<BusinessActivityPage> findPage(BusinessActivityPageQuery query) async {
    queries.add(query);
    return _nextPage;
  }

  @override
  Stream<Map<BusinessActivityKey, BusinessActivityReadModel>> watchContents(
    Iterable<BusinessActivityReadModel> currentActivities,
  ) {
    return Stream.value({
      for (final activity in currentActivities) activity.activityKey: activity,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAccountQueryService implements AccountQueryService {
  @override
  Stream<Map<String, Account>> watchAccountsById() {
    return Stream.value({
      'card': Account(
        id: 'card',
        name: '信用卡',
        type: AccountType.liability,
        balance: Money.zero(Currency.cny),
      ),
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeCreditAccountQueryService implements CreditAccountQueryService {
  const _FakeCreditAccountQueryService({
    this.dueItems = const [],
    this.monthlyBills = const [],
  });

  final List<CreditDueCalendarItemReadModel> dueItems;
  final List<MonthlyBillSummaryReadModel> monthlyBills;

  @override
  Future<List<CreditDueCalendarItemReadModel>> listDueCalendarItems(
    CreditDueCalendarQuery query,
  ) async {
    return dueItems;
  }

  @override
  Future<List<MonthlyBillSummaryReadModel>> listMonthlyBillSummaries(
    MonthlyBillSummaryQuery query,
  ) async {
    return monthlyBills;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
