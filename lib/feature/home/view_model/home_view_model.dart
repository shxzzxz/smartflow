import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../app/provider.dart';
import '../../../application/ledger/ledger_command_api.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../application/shared/app_settings_store.dart';
import '../../../application/transaction_view/transaction_view_query_api.dart';
import '../../../core/time/month_key.dart';
import 'package:smartflow/feature/shared/presentation/transaction_list_presentation.dart';
import '../../shared/provider/current_date_time_provider.dart';
import '../../shared/provider/book_providers.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/view_model/app_settings_view_model.dart';
import '../../shared/view_model/tag_selection.dart';
import '../../shared/view_model/ui_action_outcome.dart';

part 'home_view_model.g.dart';

const homeBusinessActivityPageSize = 50;
final _logger = Logger('feature.home');

@riverpod
class HomeViewModel extends _$HomeViewModel {
  @override
  HomePageState build() {
    final now = ref.watch(currentDateTimeProvider);
    return HomePageState(
      visibleMonth: DateTime(now.year, now.month),
      transactionFilter: const HomeTransactionFilter.all(),
    );
  }

  void pickMonth(DateTime month) {
    state = state.copyWith(visibleMonth: DateTime(month.year, month.month));
  }

  void shiftMonth(int delta) {
    final month = state.visibleMonth;
    state = state.copyWith(
      visibleMonth: DateTime(month.year, month.month + delta),
    );
  }

  void applyTransactionFilter({
    required Set<String>? categoryAccountIds,
    required Set<String>? settlementAccountIds,
    Set<String>? tagIds,
    bool untaggedOnly = false,
  }) {
    state = state.copyWith(
      transactionFilter: HomeTransactionFilter(
        categoryAccountIds: categoryAccountIds,
        settlementAccountIds: settlementAccountIds,
        tagIds: tagIds,
        untaggedOnly: untaggedOnly,
      ),
    );
  }

  Future<TransactionCleanupResult> deleteTransactions(Set<String> ids) {
    return ref
        .read(transactionBatchOperationAppServiceProvider)
        .deleteTransactions(
          BatchDeleteTransactionsCommand(transactionIds: ids),
        );
  }

  Future<UiActionOutcome<TagView>> createTag(String name) =>
      createTagForSelection(ref, name);

  Future<TransactionBatchTagResult> updateTags({
    required Set<String> ids,
    required TransactionTagBatchOperation operation,
    required Set<String> tagIds,
  }) {
    return ref
        .read(transactionBatchOperationAppServiceProvider)
        .updateTags(
          BatchTransactionTagsCommand(
            transactionIds: ids,
            operation: operation,
            tagIds: tagIds,
          ),
        );
  }
}

@riverpod
class HomeBatchMode extends _$HomeBatchMode {
  @override
  bool build() => false;

  void enter() => state = true;

  void exit() {
    if (!ref.mounted) return;
    state = false;
  }
}

@riverpod
Stream<BusinessActivityPage> homeBusinessActivities(
  Ref ref,
  DateTime visibleMonth,
  String? bookId,
) {
  final filter = ref.watch(
    homeViewModelProvider.select((state) => state.transactionFilter),
  );
  final service = ref.watch(businessActivityQueryServiceProvider);
  return service.watchPage(
    _homeBusinessActivityQuery(visibleMonth, filter, bookId: bookId),
  );
}

BusinessActivityPageQuery _homeBusinessActivityQuery(
  DateTime visibleMonth,
  HomeTransactionFilter filter, {
  BusinessActivityCursor? before,
  String? bookId,
}) {
  final month = MonthKey(year: visibleMonth.year, month: visibleMonth.month);
  return BusinessActivityPageQuery(
    bookId: bookId,
    categoryAccountIds: filter.categoryAccountIds,
    settlementAccountIds: filter.settlementAccountIds,
    tagIds: filter.tagIds,
    untaggedOnly: filter.untaggedOnly,
    occurredFrom: month.start,
    occurredUntil: month.nextMonthStart,
    before: before,
    limit: homeBusinessActivityPageSize,
  );
}

@riverpod
class HomeTransactionFeedViewModel extends _$HomeTransactionFeedViewModel {
  var _requestGeneration = 0;
  var _refreshRequested = false;
  HomeTransactionFilter? _activeFilter;
  String? _activeBookId;

  @override
  HomeTransactionFeedState build(DateTime visibleMonth) {
    final filter = ref.watch(
      homeViewModelProvider.select((state) => state.transactionFilter),
    );
    final bookSelection = ref.watch(bookSelectionViewModelProvider);
    if (bookSelection.hasError) {
      _requestGeneration += 1;
      return const HomeTransactionFeedState.error(message: '加载失败，请稍后重试');
    }
    final selection = bookSelection.value;
    if (selection == null) return const HomeTransactionFeedState.loading();
    final bookId = selection.queryBookId;
    if (_activeBookId != bookId) {
      _requestGeneration += 1;
      _refreshRequested = true;
    }
    _activeBookId = bookId;
    final activeFilter = _activeFilter;
    if (activeFilter != null && !identical(activeFilter, filter)) {
      _requestGeneration += 1;
      _refreshRequested = false;
    }
    _activeFilter = filter;
    final provider = homeBusinessActivitiesProvider(visibleMonth, bookId);
    final items = ref.read(provider);
    ref.listen(provider, (_, next) => _applyFirstPage(next));
    return switch (items) {
      AsyncData(:final value) => HomeTransactionFeedState.loaded(
        items: value.items,
        hasMore: value.hasMore,
        nextCursor: value.nextCursor,
      ),
      AsyncError() => const HomeTransactionFeedState.error(
        message: '加载失败，请稍后重试',
      ),
      AsyncLoading() => const HomeTransactionFeedState.loading(),
    };
  }

  void _applyFirstPage(AsyncValue<BusinessActivityPage> next) {
    final current = state;
    switch (next) {
      case AsyncData(:final value):
        _applyFirstPageData(current, value);
      case AsyncError():
        _applyFirstPageError(current);
      case AsyncLoading():
        _applyFirstPageLoading(current);
    }
  }

  void _applyFirstPageData(
    HomeTransactionFeedState current,
    BusinessActivityPage page,
  ) {
    if (_refreshRequested ||
        current is! HomeTransactionFeedLoaded ||
        current.items.length <= homeBusinessActivityPageSize) {
      _refreshRequested = false;
      _requestGeneration += 1;
      state = HomeTransactionFeedState.loaded(
        items: page.items,
        hasMore: page.hasMore,
        nextCursor: page.nextCursor,
      );
      return;
    }
    _requestGeneration += 1;
    state = current.copyWith(hasPendingRefresh: true, isLoadingMore: false);
  }

  void _applyFirstPageError(HomeTransactionFeedState current) {
    if (current is! HomeTransactionFeedLoaded) {
      state = const HomeTransactionFeedState.error(message: '加载失败，请稍后重试');
      return;
    }
    if (_refreshRequested) {
      _refreshRequested = false;
      state = current.copyWith(
        hasPendingRefresh: true,
        isRefreshing: false,
        refreshErrorMessage: '刷新交易失败，请重试',
      );
    }
  }

  void _applyFirstPageLoading(HomeTransactionFeedState current) {
    if (current is! HomeTransactionFeedLoaded) {
      state = const HomeTransactionFeedState.loading();
    }
  }

  Future<void> loadMore() async {
    final current = state;
    if (current is! HomeTransactionFeedLoaded ||
        !current.hasMore ||
        current.isLoadingMore ||
        current.nextCursor == null) {
      return;
    }
    final requestGeneration = _requestGeneration;
    state = current.copyWith(isLoadingMore: true);
    try {
      final filter = ref.read(homeViewModelProvider).transactionFilter;
      final nextPage = await ref
          .read(businessActivityQueryServiceProvider)
          .findPage(
            _homeBusinessActivityQuery(
              visibleMonth,
              filter,
              before: current.nextCursor,
              bookId: _activeBookId,
            ),
          );
      if (!ref.mounted || requestGeneration != _requestGeneration) return;
      state = current.copyWith(
        items: [...current.items, ...nextPage.items],
        hasMore: nextPage.hasMore,
        nextCursor: nextPage.nextCursor,
        isLoadingMore: false,
      );
    } catch (error, stackTrace) {
      _logger.severe('Home transaction pagination failed.', error, stackTrace);
      if (!ref.mounted || requestGeneration != _requestGeneration) return;
      state = current.copyWith(
        isLoadingMore: false,
        loadMoreErrorMessage: '加载更多交易失败，请重试',
      );
    }
  }

  void refresh() {
    final current = state;
    if (current is! HomeTransactionFeedLoaded || current.isRefreshing) return;
    _requestGeneration += 1;
    _refreshRequested = true;
    state = current.copyWith(hasPendingRefresh: false, isRefreshing: true);
    ref.invalidate(
      homeBusinessActivitiesProvider(
        visibleMonth,
        _activeBookId ?? Book.dailyId,
      ),
    );
  }
}

@riverpod
Stream<CashflowComparison> homeCashflowComparison(
  Ref ref,
  DateTime visibleMonth,
  String? bookId,
) {
  final now = ref.watch(currentDateTimeProvider);
  final month = MonthKey(year: visibleMonth.year, month: visibleMonth.month);
  final asOfDate = now.year == month.year && now.month == month.month
      ? now
      : null;
  return ref
      .watch(financialMetricsServiceProvider)
      .watchCashflowComparison(
        CashflowComparisonQuery(
          month: month,
          asOfDate: asOfDate,
          bookId: bookId,
        ),
      );
}

@riverpod
Stream<List<DailyCashflowSummary>> homeDailyCashflowSummaries(
  Ref ref,
  DateTime visibleMonth,
  String? bookId,
) {
  final month = MonthKey(year: visibleMonth.year, month: visibleMonth.month);
  return ref
      .watch(financialMetricsServiceProvider)
      .watchDailyCashflowSummaries(
        DailyCashflowSummaryQuery(month: month, bookId: bookId),
      );
}

@riverpod
HomeFilterOptionsState homeFilterOptions(Ref ref) {
  final expenseTree = ref.watch(categoryTreeProvider(AccountType.expense));
  final incomeTree = ref.watch(categoryTreeProvider(AccountType.income));
  final accounts = ref.watch(accountListProvider);

  if (expenseTree case AsyncError()) {
    return const HomeFilterOptionsState.error(message: '加载筛选项失败，请稍后重试。');
  }
  if (incomeTree case AsyncError()) {
    return const HomeFilterOptionsState.error(message: '加载筛选项失败，请稍后重试。');
  }
  if (accounts case AsyncError()) {
    return const HomeFilterOptionsState.error(message: '加载筛选项失败，请稍后重试。');
  }
  final expenseValues = expenseTree.value;
  final incomeValues = incomeTree.value;
  final accountValues = accounts.value;
  if (expenseValues == null || incomeValues == null || accountValues == null) {
    return const HomeFilterOptionsState.loading();
  }
  return HomeFilterOptionsState.loaded(
    expenseTree: expenseValues,
    incomeTree: incomeValues,
    accounts: accountValues,
  );
}

@riverpod
HomeContentState homeContent(Ref ref, DateTime visibleMonth) {
  final bookSelection = ref.watch(bookSelectionViewModelProvider);
  if (bookSelection.hasError) {
    return const HomeContentState.error(message: '加载失败，请稍后重试。');
  }
  final selection = bookSelection.value;
  if (selection == null) return const HomeContentState.loading();
  final bookId = selection.queryBookId;
  final transactions = ref.watch(
    homeTransactionFeedViewModelProvider(visibleMonth),
  );
  final comparison = ref.watch(
    homeCashflowComparisonProvider(visibleMonth, bookId),
  );
  final dailySummaries = ref.watch(
    homeDailyCashflowSummariesProvider(visibleMonth, bookId),
  );
  final accountLookup = ref.watch(accountLookupProvider);
  final budgetReport = ref.watch(monthlyBudgetReportProvider(visibleMonth));
  final cashflowPeriodMetric =
      ref.watch(appSettingsViewModelProvider).value?.cashflowPeriodMetric ??
      const AppSettings().cashflowPeriodMetric;
  final transactionListDisplayMode =
      ref
          .watch(appSettingsViewModelProvider)
          .value
          ?.transactionListDisplayMode ??
      const AppSettings().transactionListDisplayMode;

  if (comparison case AsyncError()) {
    return const HomeContentState.error(message: '加载失败，请稍后重试。');
  }
  if (dailySummaries case AsyncError()) {
    return const HomeContentState.error(message: '加载失败，请稍后重试。');
  }
  if (accountLookup case AsyncError()) {
    return const HomeContentState.error(message: '加载失败，请稍后重试。');
  }
  if (budgetReport case AsyncError()) {
    return const HomeContentState.error(message: '加载失败，请稍后重试。');
  }

  final comparisonValue = comparison.value;
  final dailySummaryValues = dailySummaries.value;
  final lookup = accountLookup.value;
  final budgetReportValue = budgetReport.value;
  if (comparisonValue == null ||
      dailySummaryValues == null ||
      lookup == null ||
      budgetReportValue == null) {
    return const HomeContentState.loading();
  }

  if (transactions case HomeTransactionFeedError(:final message)) {
    return HomeContentState.error(message: message);
  }
  if (transactions is HomeTransactionFeedLoading) {
    return const HomeContentState.loading();
  }
  final transactionValues = transactions as HomeTransactionFeedLoaded;

  return HomeContentState.loaded(
    summary: buildMonthlySummaryPresentation(
      comparisonValue,
      totalBudget: budgetReportValue.totalBudget,
      metric: cashflowPeriodMetric,
    ),
    groups: groupBusinessActivitiesByDay(
      items: transactionValues.items,
      accountLookup: lookup,
      dailySummaries: dailySummaryValues,
      displayMode: transactionListDisplayMode,
    ),
    hasMore: transactionValues.hasMore,
    isLoadingMore: transactionValues.isLoadingMore,
    loadMoreErrorMessage: transactionValues.loadMoreErrorMessage,
    hasPendingRefresh: transactionValues.hasPendingRefresh,
    isRefreshing: transactionValues.isRefreshing,
    refreshErrorMessage: transactionValues.refreshErrorMessage,
  );
}

class HomePageState {
  const HomePageState({
    required this.visibleMonth,
    required this.transactionFilter,
  });

  final DateTime visibleMonth;
  final HomeTransactionFilter transactionFilter;

  HomePageState copyWith({
    DateTime? visibleMonth,
    HomeTransactionFilter? transactionFilter,
  }) {
    return HomePageState(
      visibleMonth: visibleMonth ?? this.visibleMonth,
      transactionFilter: transactionFilter ?? this.transactionFilter,
    );
  }
}

class HomeTransactionFilter {
  HomeTransactionFilter({
    required Set<String>? categoryAccountIds,
    required Set<String>? settlementAccountIds,
    Set<String>? tagIds,
    this.untaggedOnly = false,
  }) : categoryAccountIds = categoryAccountIds == null
           ? null
           : Set.unmodifiable(categoryAccountIds),
       settlementAccountIds = settlementAccountIds == null
           ? null
           : Set.unmodifiable(settlementAccountIds),
       tagIds = tagIds == null ? null : Set.unmodifiable(tagIds);

  const HomeTransactionFilter.all()
    : categoryAccountIds = null,
      settlementAccountIds = null,
      tagIds = null,
      untaggedOnly = false;

  final Set<String>? categoryAccountIds;
  final Set<String>? settlementAccountIds;

  /// 标签维度：`null` 表示不筛选；与 [untaggedOnly] 互斥。
  final Set<String>? tagIds;
  final bool untaggedOnly;

  bool get isActive =>
      categoryAccountIds != null ||
      settlementAccountIds != null ||
      tagIds != null ||
      untaggedOnly;
}

sealed class HomeFilterOptionsState {
  const HomeFilterOptionsState();

  const factory HomeFilterOptionsState.loading() = HomeFilterOptionsLoading;

  const factory HomeFilterOptionsState.error({required String message}) =
      HomeFilterOptionsError;

  const factory HomeFilterOptionsState.loaded({
    required List<CategoryNode> expenseTree,
    required List<CategoryNode> incomeTree,
    required List<Account> accounts,
  }) = HomeFilterOptionsLoaded;
}

final class HomeFilterOptionsLoading extends HomeFilterOptionsState {
  const HomeFilterOptionsLoading();
}

final class HomeFilterOptionsError extends HomeFilterOptionsState {
  const HomeFilterOptionsError({required this.message});

  final String message;
}

final class HomeFilterOptionsLoaded extends HomeFilterOptionsState {
  const HomeFilterOptionsLoaded({
    required this.expenseTree,
    required this.incomeTree,
    required this.accounts,
  });

  final List<CategoryNode> expenseTree;
  final List<CategoryNode> incomeTree;
  final List<Account> accounts;
}

sealed class HomeContentState {
  const HomeContentState();

  const factory HomeContentState.loading() = HomeContentLoading;

  const factory HomeContentState.error({required String message}) =
      HomeContentError;

  const factory HomeContentState.loaded({
    required CashflowSummaryPresentation summary,
    required List<TransactionDayGroup> groups,
    required bool hasMore,
    required bool isLoadingMore,
    String? loadMoreErrorMessage,
    required bool hasPendingRefresh,
    required bool isRefreshing,
    String? refreshErrorMessage,
  }) = HomeContentLoaded;
}

final class HomeContentLoading extends HomeContentState {
  const HomeContentLoading();
}

final class HomeContentError extends HomeContentState {
  const HomeContentError({required this.message});

  final String message;
}

final class HomeContentLoaded extends HomeContentState {
  const HomeContentLoaded({
    required this.summary,
    required this.groups,
    required this.hasMore,
    required this.isLoadingMore,
    this.loadMoreErrorMessage,
    required this.hasPendingRefresh,
    required this.isRefreshing,
    this.refreshErrorMessage,
  });

  final CashflowSummaryPresentation summary;
  final List<TransactionDayGroup> groups;
  final bool hasMore;
  final bool isLoadingMore;
  final String? loadMoreErrorMessage;
  final bool hasPendingRefresh;
  final bool isRefreshing;
  final String? refreshErrorMessage;
}

sealed class HomeTransactionFeedState {
  const HomeTransactionFeedState();

  const factory HomeTransactionFeedState.loading() = HomeTransactionFeedLoading;

  const factory HomeTransactionFeedState.error({required String message}) =
      HomeTransactionFeedError;

  const factory HomeTransactionFeedState.loaded({
    required List<BusinessActivityReadModel> items,
    required bool hasMore,
    BusinessActivityCursor? nextCursor,
    bool isLoadingMore,
    String? loadMoreErrorMessage,
    bool hasPendingRefresh,
    bool isRefreshing,
    String? refreshErrorMessage,
  }) = HomeTransactionFeedLoaded;
}

final class HomeTransactionFeedLoading extends HomeTransactionFeedState {
  const HomeTransactionFeedLoading();
}

final class HomeTransactionFeedError extends HomeTransactionFeedState {
  const HomeTransactionFeedError({required this.message});

  final String message;
}

final class HomeTransactionFeedLoaded extends HomeTransactionFeedState {
  const HomeTransactionFeedLoaded({
    required this.items,
    required this.hasMore,
    this.nextCursor,
    this.isLoadingMore = false,
    this.loadMoreErrorMessage,
    this.hasPendingRefresh = false,
    this.isRefreshing = false,
    this.refreshErrorMessage,
  });

  final List<BusinessActivityReadModel> items;
  final bool hasMore;
  final BusinessActivityCursor? nextCursor;
  final bool isLoadingMore;
  final String? loadMoreErrorMessage;
  final bool hasPendingRefresh;
  final bool isRefreshing;
  final String? refreshErrorMessage;

  HomeTransactionFeedLoaded copyWith({
    List<BusinessActivityReadModel>? items,
    bool? hasMore,
    BusinessActivityCursor? nextCursor,
    bool? isLoadingMore,
    String? loadMoreErrorMessage,
    bool? hasPendingRefresh,
    bool? isRefreshing,
    String? refreshErrorMessage,
  }) {
    return HomeTransactionFeedLoaded(
      items: items ?? this.items,
      hasMore: hasMore ?? this.hasMore,
      nextCursor: nextCursor ?? this.nextCursor,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreErrorMessage: loadMoreErrorMessage,
      hasPendingRefresh: hasPendingRefresh ?? this.hasPendingRefresh,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      refreshErrorMessage: refreshErrorMessage,
    );
  }
}
