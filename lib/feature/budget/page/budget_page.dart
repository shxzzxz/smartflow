import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/ledger/ledger_query_api.dart';
import '../../../app/ledger_configuration_provider.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/time/month_key.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/chart.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import '../../shared/presentation/account_lookup.dart';
import '../../shared/presentation/transaction_list_presentation.dart';
import 'package:smartflow/feature/shared/widget/finance/cashflow_summary_card.dart';
import 'package:smartflow/feature/shared/presentation/finance_tone.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/widget/finance/money_text.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon_bubble.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_feed.dart';
import 'package:smartflow/design_system/widget/chart/app_chart_card.dart';
import 'package:smartflow/feature/shared/widget/analytics/category_progress_list_item.dart';
import 'package:smartflow/design_system/widget/picker/tree_select/app_tree_select.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../../shared/view_model/app_settings_view_model.dart';
import '../presentation/budget_transaction_presentation.dart';
import '../view_model/budget_view_model.dart';
import '../widget/budget_trend_chart.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

class BudgetPage extends ConsumerStatefulWidget {
  const BudgetPage({this.initialMonth, super.key});

  final DateTime? initialMonth;

  @override
  ConsumerState<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends ConsumerState<BudgetPage> {
  DateTime? get initialMonth => widget.initialMonth;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(() async {
      if (!mounted) return;
      await _copyPreviousMonthBudgetsOnOpen();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(budgetPageProvider(initialMonth));
    final viewModelProvider = budgetViewModelProvider(initialMonth);
    final loaded = state.content is BudgetContentLoaded
        ? state.content as BudgetContentLoaded
        : null;
    final hasBudgets =
        loaded != null &&
        (loaded.report.totalBudget != null ||
            loaded.report.categoryGroups.isNotEmpty);
    final totalBudget = loaded?.report.totalBudget;
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title:
                  '${state.visibleMonth.year}年${state.visibleMonth.month}月预算',
              actions: [
                AppHeaderIconButton(
                  icon: RemixIcons.add_line,
                  tooltip: '新增预算',
                  onPressed: () => _addCategoryBudget(
                    context,
                    ref,
                    report: loaded?.report,
                    categories: loaded?.categories ?? const [],
                    provider: viewModelProvider,
                  ),
                ),
                AppPopupMenuButton(
                  tooltip: '更多',
                  icon: RemixIcons.more_2_fill,
                  items: [
                    AppPopupMenuAction(
                      label: '设置总预算',
                      icon: RemixIcons.edit_line,
                      onPressed: loaded == null
                          ? null
                          : () => _editBudget(
                              context,
                              ref,
                              provider: viewModelProvider,
                              existing: loaded.report.totalBudget,
                              title: '设置总预算',
                            ),
                    ),
                    AppPopupMenuAction(
                      label: '查看总预算交易',
                      icon: RemixIcons.file_list_3_line,
                      onPressed: totalBudget == null || loaded == null
                          ? null
                          : () => _openBudgetDetail(
                              context,
                              totalBudget.id,
                              loaded.report.month,
                            ),
                    ),
                    AppPopupMenuAction(
                      label: '清空本月预算',
                      icon: RemixIcons.delete_bin_line,
                      onPressed: hasBudgets
                          ? () => _clearMonthBudgets(
                              context,
                              ref,
                              provider: viewModelProvider,
                            )
                          : null,
                    ),
                    AppPopupMenuToggle(
                      label: '复制上月预算',
                      value: state.copyEnabled,
                      onChanged: (value) =>
                          _setCopyEnabled(context, ref, value),
                    ),
                  ],
                ),
              ],
            ),
            Expanded(
              child: switch (state.content) {
                BudgetContentLoaded(:final report, :final categories) =>
                  _BudgetContent(
                    report: report,
                    categories: categories,
                    viewModelProvider: viewModelProvider,
                  ),
                BudgetContentError(:final message) => _BudgetMessage(
                  icon: RemixIcons.error_warning_line,
                  message: message,
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copyPreviousMonthBudgetsOnOpen() async {
    final outcome = await ref
        .read(budgetViewModelProvider(initialMonth).notifier)
        .copyPreviousMonthBudgetsOnOpen();
    if (!mounted || outcome is UiActionSuccess) return;
    if (outcome case UiActionFailure(:final error)) {
      _showMessage(context, error.message);
    }
  }

  Future<void> _clearMonthBudgets(
    BuildContext context,
    WidgetRef ref, {
    required BudgetViewModelProvider provider,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('清空本月预算？'),
        content: const Text('将删除本月总预算和全部分类预算，不会影响交易和分类。'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            label: '清空',
            style: const SfButtonStyle.borderless(
              colors: SfButtonDefaults.danger,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final outcome = await ref.read(provider.notifier).clearMonthBudgets();
    if (!context.mounted) return;
    _showOutcome(context, outcome, '本月预算已清空');
  }

  Future<void> _setCopyEnabled(
    BuildContext context,
    WidgetRef ref,
    bool enabled,
  ) async {
    final outcome = await ref
        .read(appSettingsViewModelProvider.notifier)
        .setCopyPreviousMonthBudgetsOnOpen(enabled);
    if (!context.mounted) return;
    _showOutcome(context, outcome, enabled ? '已开启复制上月预算' : '已关闭复制上月预算');
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _addCategoryBudget(
    BuildContext context,
    WidgetRef ref, {
    required MonthlyBudgetReport? report,
    required List<CategoryNode> categories,
    required BudgetViewModelProvider provider,
  }) async {
    if (report == null) return;
    final Set<String> budgetedIds = {
      for (final group in report.categoryGroups)
        for (final budget in group.budgets)
          if (budget.categoryId != null) budget.categoryId!,
    };
    final available =
        [
              for (final node in categories)
                CategoryNode(
                  account: node.account,
                  children: [
                    for (final child in node.children)
                      if (!budgetedIds.contains(child.id)) child,
                  ],
                ),
            ]
            .where(
              (node) =>
                  !budgetedIds.contains(node.account.id) ||
                  node.children.isNotEmpty,
            )
            .toList();
    if (available.isEmpty) {
      _showMessage(context, '所有支出分类都已设置预算');
      return;
    }
    final selected = await showModalBottomSheet<Account>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: FractionallySizedBox(
          heightFactor: AppComponentTokens.selectionSheetMaxHeightFactor,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.space16),
                child: Text(
                  '选择支出分类',
                  style: sheetContext.appTextStyles.sectionTitleStrong,
                ),
              ),
              Expanded(
                child: AppTreeSelect<Account>(
                  nodes: [
                    for (final node in available)
                      TreeNode(
                        key: node.account.id,
                        label: node.account.name,
                        data: node.account,
                        children: [
                          for (final child in node.children)
                            TreeNode(
                              key: child.id,
                              label: child.name,
                              data: child,
                            ),
                        ],
                      ),
                  ],
                  isEnabled: (node) => !budgetedIds.contains(node.key),
                  leadingBuilder: (_, node) => BusinessIconBubble(
                    size: AppSpacing.space40,
                    child: BusinessIcon(
                      iconRef: node.data.iconKey,
                      size: AppSpacing.space24,
                    ),
                  ),
                  onSelected: (node) =>
                      Navigator.of(sheetContext).pop(node.data),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (selected == null || !context.mounted) return;
    await _editBudget(
      context,
      ref,
      provider: provider,
      categoryId: selected.id,
      title: selected.name,
    );
  }
}

void _openBudgetDetail(BuildContext context, String budgetId, MonthKey month) {
  context.push(
    Uri(
      path: '/budget/$budgetId',
      queryParameters: {'month': month.toString()},
    ).toString(),
  );
}

class BudgetDetailPage extends ConsumerWidget {
  const BudgetDetailPage({
    required this.budgetId,
    required this.month,
    super.key,
  });

  final String budgetId;
  final DateTime month;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(budgetDetailPageProvider(budgetId, month));
    return AppScaffold(
      body: SafeArea(
        child: switch (state) {
          BudgetDetailPageLoaded(
            :final month,
            :final progress,
            :final transactions,
            :final accountLookup,
          ) =>
            _BudgetDetailContent(
              month: month,
              progress: progress,
              transactions: transactions,
              accountLookup: accountLookup,
              viewModelProvider: budgetViewModelProvider(this.month),
            ),
          BudgetDetailPageNotFound() => const _BudgetMessage(
            icon: RemixIcons.inbox_line,
            message: '预算不存在',
          ),
          BudgetDetailPageError(:final message) => _BudgetMessage(
            icon: RemixIcons.error_warning_line,
            message: message,
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _BudgetContent extends ConsumerStatefulWidget {
  const _BudgetContent({
    required this.report,
    required this.categories,
    required this.viewModelProvider,
  });

  final MonthlyBudgetReport report;
  final List<CategoryNode> categories;
  final BudgetViewModelProvider viewModelProvider;

  @override
  ConsumerState<_BudgetContent> createState() => _BudgetContentState();
}

class _BudgetContentState extends ConsumerState<_BudgetContent> {
  final _collapsedGroupIds = <String>{};

  @override
  void didUpdateWidget(covariant _BudgetContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.report, widget.report)) {
      _collapsedGroupIds.removeWhere(
        (id) => !widget.report.categoryGroups.any((group) => group.id == id),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final control = ref.watch(widget.viewModelProvider);
    final groups =
        control.categoryGroups.isEmpty && report.categoryGroups.isNotEmpty
        ? report.categoryGroups
        : control.categoryGroups;
    return ReorderableListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space16,
        AppSpacing.space4,
        AppSpacing.space16,
        AppSpacing.space24,
      ),
      buildDefaultDragHandles: false,
      header: Column(
        children: [
          if (report.totalBudget case final total?) ...[
            _BudgetSummary(progress: total),
            const SizedBox(height: AppSpacing.space16),
            _TrendSection(month: report.month, progress: total),
          ] else
            const AppSurface(
              child: AppEmptyState(
                layout: AppEmptyStateLayout.inline,
                icon: Icon(RemixIcons.funds_line),
                title: '还没有设置本月总预算',
              ),
            ),
          const SizedBox(height: AppSpacing.space12),
          if (groups.isEmpty)
            const _BudgetMessage(
              icon: RemixIcons.price_tag_3_line,
              message: '还没有设置预算',
            ),
        ],
      ),
      footer: const SizedBox(height: AppSpacing.space4),
      itemCount: groups.length,
      onReorderItem: _reorderGroups,
      itemBuilder: (context, index) {
        final group = groups[index];
        return Padding(
          key: ValueKey(group.id),
          padding: EdgeInsets.only(
            bottom: index == groups.length - 1 ? 0 : AppSpacing.space12,
          ),
          child: _CategoryBudgetGroupCard(
            group: group,
            month: report.month,
            groupIndex: index,
            expanded: !_collapsedGroupIds.contains(group.id),
            reorderEnabled: !control.savingOrder,
            onToggleExpanded: () => _toggleGroup(group.id),
            onReorderChild: (oldIndex, newIndex) =>
                _reorderChildren(index, oldIndex, newIndex),
          ),
        );
      },
    );
  }

  void _toggleGroup(String groupId) {
    setState(() {
      if (!_collapsedGroupIds.add(groupId)) {
        _collapsedGroupIds.remove(groupId);
      }
    });
  }

  Future<void> _reorderGroups(int oldIndex, int newIndex) async {
    final outcome = await ref
        .read(widget.viewModelProvider.notifier)
        .reorderBudgetGroups(oldIndex, newIndex);
    if (!mounted || outcome is UiActionSuccess) return;
    _showOutcome(context, outcome, '分类预算顺序更新失败');
  }

  Future<void> _reorderChildren(
    int groupIndex,
    int oldIndex,
    int newIndex,
  ) async {
    final outcome = await ref
        .read(widget.viewModelProvider.notifier)
        .reorderBudgetsWithinGroup(groupIndex, oldIndex, newIndex);
    if (!mounted || outcome is UiActionSuccess) return;
    _showOutcome(context, outcome, '分类预算顺序更新失败');
  }
}

class _BudgetDetailContent extends ConsumerWidget {
  const _BudgetDetailContent({
    required this.month,
    required this.progress,
    required this.transactions,
    required this.accountLookup,
    required this.viewModelProvider,
  });

  final MonthKey month;
  final BudgetProgress progress;
  final List<TransactionReadModel> transactions;
  final AccountLookup accountLookup;
  final BudgetViewModelProvider viewModelProvider;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTotalBudget = progress.categoryId == null;
    final transactionGroups = budgetTransactionGroups(
      transactions: transactions,
      accountLookup: accountLookup,
      categoryId: progress.categoryId,
    );
    return Column(
      children: [
        AppPageHeader(
          title: progress.name,
          actions: [
            AppHeaderIconButton(
              icon: RemixIcons.edit_line,
              tooltip: isTotalBudget ? '编辑总预算' : '编辑分类预算',
              onPressed: () => _editBudget(
                context,
                ref,
                provider: viewModelProvider,
                existing: progress,
                popOnDelete: true,
              ),
            ),
          ],
        ),
        Expanded(
          child: TransactionFeedScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space16,
              AppSpacing.space8,
              AppSpacing.space16,
              AppSpacing.space24,
            ),
            leading: [
              _BudgetSummary(progress: progress),
              const SizedBox(height: AppSpacing.space16),
              _TrendSection(month: month, progress: progress),
              const SizedBox(height: AppSpacing.space20),
              Text(
                isTotalBudget ? '预算交易' : '分类交易',
                style: context.appTextStyles.sectionTitleStrong,
              ),
              const SizedBox(height: AppSpacing.space12),
            ],
            groups: transactionGroups,
            emptyMessage: isTotalBudget ? '本月暂无计入预算的交易' : '本月暂无计入预算的分类交易',
            emptyState: null,
            showDailyTotals: false,
          ),
        ),
      ],
    );
  }
}

class _BudgetSummary extends StatelessWidget {
  const _BudgetSummary({required this.progress});

  final BudgetProgress progress;

  @override
  Widget build(BuildContext context) {
    return CashflowSummaryCard(
      showCaptions: false,
      summary: CashflowSummaryPresentation(
        metrics: [
          CashflowSummaryMetricPresentation(
            label: '预算',
            amount: progress.budget,
            caption: '',
            tone: FinanceTone.primary,
          ),
          CashflowSummaryMetricPresentation(
            label: '已用',
            amount: progress.spent,
            caption: '',
            tone: FinanceTone.expense,
          ),
          CashflowSummaryMetricPresentation(
            label: progress.isOverspent ? '超支' : '剩余',
            amount: progress.remaining.abs(),
            caption: '',
            tone: progress.isOverspent
                ? FinanceTone.expense
                : FinanceTone.neutral,
          ),
        ],
      ),
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.month, required this.progress});

  final MonthKey month;
  final BudgetProgress progress;

  @override
  Widget build(BuildContext context) {
    return AppChartCard(
      title: '预算趋势',
      chart: BudgetTrendChart(month: month, progress: progress),
      expandedReservedHeight: AppChartGeometry.interactiveLegendReservedHeight,
      expandedChartBuilder: (height) =>
          BudgetTrendChart(month: month, progress: progress, height: height),
    );
  }
}

class _CategoryBudgetGroupCard extends StatelessWidget {
  const _CategoryBudgetGroupCard({
    required this.group,
    required this.month,
    required this.groupIndex,
    required this.expanded,
    required this.reorderEnabled,
    required this.onToggleExpanded,
    required this.onReorderChild,
  });

  final BudgetCategoryGroup group;
  final MonthKey month;
  final int groupIndex;
  final bool expanded;
  final bool reorderEnabled;
  final VoidCallback onToggleExpanded;
  final ReorderCallback onReorderChild;

  @override
  Widget build(BuildContext context) {
    final root = group.rootBudget;
    return AppSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space16),
        child: Column(
          children: [
            _BudgetGroupHeader(
              name: group.name,
              iconKey: group.iconKey,
              expanded: expanded,
              onToggle: onToggleExpanded,
              groupIndex: groupIndex,
              reorderEnabled: reorderEnabled,
            ),
            if (expanded) ...[
              if (root case final root?)
                _BudgetRow(
                  name: root.name,
                  iconKey: root.iconKey,
                  progress: root,
                  onTap: () => _openBudgetDetail(context, root.id, month),
                ),
              ReorderableListView.builder(
                shrinkWrap: true,
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: group.childBudgets.length,
                onReorderItem: onReorderChild,
                itemBuilder: (context, index) {
                  final child = group.childBudgets[index];
                  return Column(
                    key: ValueKey(child.id),
                    children: [
                      Divider(
                        height: 1,
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                      ReorderableDelayedDragStartListener(
                        index: index,
                        enabled: reorderEnabled,
                        child: _BudgetRow(
                          name: child.name,
                          iconKey: child.iconKey,
                          progress: child,
                          onTap: () =>
                              _openBudgetDetail(context, child.id, month),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BudgetGroupHeader extends StatelessWidget {
  const _BudgetGroupHeader({
    required this.name,
    required this.iconKey,
    required this.expanded,
    required this.onToggle,
    required this.groupIndex,
    required this.reorderEnabled,
  });

  final String name;
  final String? iconKey;
  final bool expanded;
  final VoidCallback onToggle;
  final int groupIndex;
  final bool reorderEnabled;

  @override
  Widget build(BuildContext context) {
    return ReorderableDelayedDragStartListener(
      index: groupIndex,
      enabled: reorderEnabled,
      child: InkWell(
        onTap: onToggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.space48 + AppSpacing.space16,
          ),
          child: Row(
            children: [
              BusinessIconBubble(
                size: AppSpacing.space40,
                child: BusinessIcon(iconRef: iconKey, size: AppSpacing.space24),
              ),
              const SizedBox(width: AppSpacing.space8),
              Expanded(
                child: Text(
                  name,
                  style: context.appTextStyles.groupTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              SfIconButton(
                tooltip: expanded ? '收起分组' : '展开分组',
                icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                onPressed: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({
    required this.name,
    required this.iconKey,
    required this.progress,
    this.onTap,
  });

  final String name;
  final String? iconKey;
  final BudgetProgress progress;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return CategoryProgressListItem(
      title: name,
      progress: progress.usedRatio,
      color: colors.primary,
      leading: _BudgetRowLeading(iconKey: iconKey),
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          MoneyText(
            money: progress.budget,
            semantic: MoneySemantic.neutral,
            style: context.financeTextStyles.amountList,
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(
            progress.isOverspent
                ? '超支 ${progress.remaining.abs().format()}'
                : '余${progress.remaining.format()}',
            style: context.appTextStyles.listSupporting.copyWith(
              color: progress.isOverspent
                  ? colors.error
                  : colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
      onTap: onTap ?? () {},
    );
  }
}

class _BudgetRowLeading extends StatelessWidget {
  const _BudgetRowLeading({required this.iconKey});

  final String? iconKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        BusinessIconBubble(
          size: AppSpacing.space40,
          child: BusinessIcon(iconRef: iconKey, size: AppSpacing.space24),
        ),
      ],
    );
  }
}

class _BudgetMessage extends StatelessWidget {
  const _BudgetMessage({required this.icon, required this.message});

  final IconData icon;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.onSurfaceVariant),
            const SizedBox(height: AppSpacing.space8),
            Text(message, style: context.appTextStyles.listSupporting),
          ],
        ),
      ),
    );
  }
}

class _BudgetAmountSheet extends StatefulWidget {
  const _BudgetAmountSheet({
    required this.title,
    required this.currency,
    this.existing,
  });

  final String title;
  final Currency currency;
  final BudgetProgress? existing;

  @override
  State<_BudgetAmountSheet> createState() => _BudgetAmountSheetState();
}

class _BudgetAmountSheetState extends State<_BudgetAmountSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller = TextEditingController(
    text: widget.existing?.budget.format() ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.space20,
          0,
          AppSpacing.space20,
          AppSpacing.space16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.title,
                style: context.appTextStyles.sectionTitleStrong,
              ),
              const SizedBox(height: AppSpacing.space12),
              MoneyPlainFormRow(
                label: '预算金额',
                controller: _controller,
                currency: widget.currency,
                hintText: Money.zero(widget.currency).format(),
                requiredIndicator: true,
                validator: (value) =>
                    validatePositiveMoneyText(value, currency: widget.currency),
              ),
              const SizedBox(height: AppSpacing.space16),
              SfButton(
                onPressed: _submit,
                label: widget.existing == null ? '设置预算' : '保存',
              ),
              if (widget.existing != null) ...[
                const SizedBox(height: AppSpacing.space8),
                SfButton(
                  onPressed: () => Navigator.of(
                    context,
                  ).pop(const _BudgetEditorResult.delete()),
                  label: '删除预算',
                  style: const SfButtonStyle.borderless(),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final amount = Money.tryParse(_controller.text, currency: widget.currency);
    if (amount == null) return;
    Navigator.of(context).pop(_BudgetEditorResult.save(amount));
  }
}

class _BudgetEditorResult {
  const _BudgetEditorResult.save(this.amount) : delete = false;
  const _BudgetEditorResult.delete() : amount = null, delete = true;

  final Money? amount;
  final bool delete;
}

Future<void> _editBudget(
  BuildContext context,
  WidgetRef ref, {
  required BudgetViewModelProvider provider,
  BudgetProgress? existing,
  String? categoryId,
  String? title,
  bool popOnDelete = false,
}) async {
  final result = await showModalBottomSheet<_BudgetEditorResult>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _BudgetAmountSheet(
      title: title ?? existing?.name ?? '设置总预算',
      existing: existing,
      currency:
          existing?.budget.currency ?? ref.read(ledgerBaseCurrencyProvider),
    ),
  );
  if (result == null || !context.mounted) return;
  if (result.delete) {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('删除预算？'),
        content: const Text('仅删除预算设置，不会影响交易和分类。'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            label: '删除',
            style: const SfButtonStyle.borderless(
              colors: SfButtonDefaults.danger,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final outcome = await ref
        .read(provider.notifier)
        .deleteBudget(existing!.id);
    if (!context.mounted) return;
    _showOutcome(context, outcome, '预算已删除');
    if (outcome is UiActionSuccess && popOnDelete && context.canPop()) {
      context.pop();
    }
    return;
  }
  final outcome = await ref
      .read(provider.notifier)
      .setBudget(
        amount: result.amount!,
        categoryId: existing?.categoryId ?? categoryId,
      );
  if (!context.mounted) return;
  _showOutcome(context, outcome, existing == null ? '预算已设置' : '预算已更新');
}

void _showOutcome(
  BuildContext context,
  UiActionOutcome<void> outcome,
  String successMessage,
) {
  final message = switch (outcome) {
    UiActionSuccess() => successMessage,
    UiActionFailure(:final error) => error.message,
  };
  _showMessage(context, message);
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
