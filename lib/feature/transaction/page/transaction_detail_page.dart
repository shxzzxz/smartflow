import '../../book/widget/book_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/ledger/ledger_command_api.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../application/transaction_view/transaction_view_query_api.dart';
import '../../../core/money/money.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import '../../../domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/feature/shared/presentation/account_endpoint.dart';
import 'package:smartflow/feature/shared/widget/account/account_endpoint_view.dart';
import 'package:smartflow/feature/shared/widget/account/account_picker_sheet.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/widget/finance/money_text.dart';
import 'package:smartflow/feature/shared/widget/tag/tag_badge.dart';
import 'package:smartflow/feature/shared/widget/tag/tag_multi_select_sheet.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_avatar.dart';
import '../../shared/provider/tag_providers.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/transaction_detail_presentation.dart';
import '../view_model/transaction_detail/transaction_detail_state.dart';
import '../view_model/transaction_detail/transaction_detail_view_model.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';

class TransactionDetailPage extends ConsumerWidget {
  const TransactionDetailPage({required this.transactionId, super.key});

  final String transactionId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stateAsync = ref.watch(
      transactionDetailViewModelProvider(transactionId),
    );
    final loaded = stateAsync.asData?.value;

    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '交易详情',
              actions: [
                if (loaded is TransactionDetailLoaded) ...[
                  AppHeaderIconButton(
                    onPressed: loaded.submitting
                        ? null
                        : () => _confirmDelete(context, ref),
                    icon: RemixIcons.delete_bin_line,
                    tooltip: '删除',
                  ),
                  AppPopupMenuButton(
                    icon: RemixIcons.more_2_line,
                    tooltip: '更多',
                    items: [
                      if (loaded.showExcludeStats)
                        AppPopupMenuToggle(
                          label: '不计入收支',
                          value: loaded.excludeStats,
                          onChanged:
                              loaded.canEditReportingFlags && !loaded.submitting
                              ? (next) =>
                                    _toggleExcludeStats(context, ref, next)
                              : null,
                        ),
                    ],
                  ),
                ],
              ],
            ),
            Expanded(
              child: stateAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    const Center(child: Text('交易详情加载失败，请稍后重试。')),
                data: (state) {
                  return switch (state) {
                    TransactionDetailNotFound() => const Center(
                      child: Text('交易不存在'),
                    ),
                    TransactionDetailLoaded() => _DetailBody(state: state),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _toggleExcludeStats(
    BuildContext context,
    WidgetRef ref,
    bool next,
  ) async {
    final outcome = await ref
        .read(transactionDetailViewModelProvider(transactionId).notifier)
        .toggleExcludeStats(next);
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome);
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final loaded = ref
        .read(transactionDetailViewModelProvider(transactionId))
        .value;
    if (loaded is! TransactionDetailLoaded) return;
    if (loaded.behavior.deletePermission case DetailEditDenied(:final reason)) {
      _showMessage(context, reason);
      return;
    }
    final message = loaded.behavior.deleteMessage;
    final item = loaded.context.businessItem;
    final amortizationProjection = loaded.context.transactionProjection;
    final title = switch (item) {
      AmortizationBusinessActivityItem()
          when amortizationProjection is AmortizationTransactionProjection &&
              amortizationProjection.factKind ==
                  AmortizationTransactionFactKind.refund =>
        '删除摊销退款',
      AmortizationBusinessActivityItem()
          when amortizationProjection is AmortizationTransactionProjection &&
              (amortizationProjection.factKind ==
                      AmortizationTransactionFactKind.terminationRecognition ||
                  amortizationProjection.factKind ==
                      AmortizationTransactionFactKind.terminationReturn) =>
        '删除摊销终止',
      AmortizationBusinessActivityItem() => '删除摊销计划',
      _ => '删除交易',
    };
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final outcome = await ref
        .read(transactionDetailViewModelProvider(transactionId).notifier)
        .delete();
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome, success: () => context.pop());
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.state});

  final TransactionDetailLoaded state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transferFee = transactionTransferFee(state.detail);
    final transferDiscount = transactionTransferDiscount(state.detail);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space16,
              AppSpacing.space12,
              AppSpacing.space16,
              AppSpacing.space24,
            ),
            children: [
              _HeroCard(hero: state.hero),
              if (state.refund != null || state.advance != null) ...[
                const SizedBox(height: AppSpacing.space12),
                _RefundAdvanceCard(
                  refund: state.refund,
                  advance: state.advance,
                ),
              ],
              if (transferFee != null || transferDiscount != null) ...[
                const SizedBox(height: AppSpacing.space12),
                _TransferAdjustmentCard(detail: state.detail),
              ],
              const SizedBox(height: AppSpacing.space12),
              _PrimaryMetaCard(
                state: state,
                onOccurredAtTap: () => _editOccurredAt(context, ref),
                onPostedAtTap: () => _editPostedAt(context, ref),
                onAccountTap: (row) => _handleAccountTap(context, ref, row),
                onNoteTap: () => _editNote(context, ref),
                onBookTap: () => _editBook(context, ref, state),
              ),
              if (state.businessModules.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.space12),
                _BusinessModulesCard(modules: state.businessModules),
              ],
              if (state.allocationBreakdowns.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.space12),
                _AllocationBreakdownCard(
                  key: const ValueKey('detail-allocation-card'),
                  breakdowns: state.allocationBreakdowns,
                ),
              ],
              const SizedBox(height: AppSpacing.space12),
              _TagBudgetCard(
                key: const ValueKey('detail-tag-card'),
                state: state,
              ),
            ],
          ),
        ),
        _ActionBar(state: state),
      ],
    );
  }

  Future<void> _editBook(
    BuildContext context,
    WidgetRef ref,
    TransactionDetailLoaded state,
  ) async {
    final id = await pickBook(
      context,
      books: state.bookOptions,
      selectedBookId: state.detail.bookId,
    );
    if (id == null || !context.mounted) return;
    final outcome = await ref
        .read(transactionDetailViewModelProvider(state.transactionId).notifier)
        .changeBook(id);
    if (!context.mounted) return;
    if (outcome case UiActionFailure<void>(:final error)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _editNote(BuildContext context, WidgetRef ref) async {
    switch (state.behavior.canEditNote) {
      case DetailEditDenied(:final reason):
        _showMessage(context, reason);
        return;
      case DetailEditAllowed():
        break;
    }
    final current = state.noteText ?? '';
    final controller = TextEditingController(text: current);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('编辑备注'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            style: ctx.appTextStyles.inputText,
            decoration: InputDecoration(
              hintText: '为这笔交易写点备注',
              border: OutlineInputBorder(),
              hintStyle: ctx.appTextStyles.inputText.copyWith(
                color: Theme.of(ctx).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('取消'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
              child: const Text('保存'),
            ),
          ],
        );
      },
    );
    await WidgetsBinding.instance.endOfFrame;
    controller.dispose();
    if (!context.mounted || updated == null || updated == current) return;
    final outcome = await ref
        .read(transactionDetailViewModelProvider(state.transactionId).notifier)
        .changeNote(updated.isEmpty ? null : updated);
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome, successMessage: '备注已更新');
  }

  Future<void> _editOccurredAt(BuildContext context, WidgetRef ref) async {
    switch (state.behavior.canEditOccurredAt) {
      case DetailEditDenied(:final reason):
        _showMessage(context, reason);
        return;
      case DetailEditAllowed():
        break;
    }
    final current = state.detail.occurredAt;
    final updated = await showAppDateTimePicker(
      context: context,
      initialDateTime: current,
      title: '选择交易时间',
    );
    if (updated == null || !context.mounted || updated == current) return;
    final outcome = await ref
        .read(transactionDetailViewModelProvider(state.transactionId).notifier)
        .changeOccurredAt(updated);
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome, successMessage: '交易时间已更新');
  }

  Future<void> _editPostedAt(BuildContext context, WidgetRef ref) async {
    switch (state.behavior.canEditPostedAt) {
      case DetailEditDenied(:final reason):
        _showMessage(context, reason);
        return;
      case DetailEditAllowed():
        break;
    }
    final current = state.detail.postedAt;
    final updated = await showAppDateTimePicker(
      context: context,
      initialDateTime: current,
      title: '选择入账时间',
    );
    if (updated == null || !context.mounted || updated == current) return;
    final outcome = await ref
        .read(transactionDetailViewModelProvider(state.transactionId).notifier)
        .changePostedAt(updated);
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome, successMessage: '入账时间已更新');
  }

  Future<void> _handleAccountTap(
    BuildContext context,
    WidgetRef ref,
    DetailAccountRow row,
  ) async {
    final editPurpose = row.editPurpose;
    if (editPurpose == null) return;
    switch (row.permission) {
      case DetailEditDenied(:final reason):
        _showMessage(context, reason);
        return;
      case DetailEditAllowed():
        break;
    }
    final viewModel = ref.read(
      transactionDetailViewModelProvider(state.transactionId).notifier,
    );
    final accounts = await viewModel.accountOptions(
      editPurpose,
      currentAccountId: row.accountId,
    );
    if (!context.mounted) return;
    final selectedId = await showAccountPickerSheet(
      context: context,
      accounts: accounts,
      selectedId: row.accountId,
    );
    if (selectedId == null || selectedId == row.accountId) return;
    final outcome = await viewModel.changeAccount(
      editPurpose,
      selectedId,
      currentAccountId: row.accountId,
    );
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome, successMessage: '${row.label}已更新');
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.hero});

  final DetailHero hero;

  @override
  Widget build(BuildContext context) {
    final textStyles = context.appTextStyles;
    return AppSurface(
      key: const ValueKey('detail-category-card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space16),
        child: Row(
          children: [
            TransactionAvatar(
              businessPurpose: hero.businessPurpose,
              hasMultipleCategories: hero.hasMultipleCategories,
              preferCategoryArtwork: hero.preferCategoryArtwork,
              kind: hero.avatarKind,
              iconKey: hero.iconKey,
              iconSize: AppSpacing.space28,
            ),
            const SizedBox(width: AppSpacing.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    hero.title,
                    style: textStyles.subsectionTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hero.subtitle != null) ...[
                    const SizedBox(height: AppSpacing.space4),
                    Text(
                      hero.subtitle!,
                      style: textStyles.listSupporting,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space12),
            Expanded(
              child: Text(
                '${hero.amount.currency.code} ${hero.showSign && hero.amount.minorUnits > 0 ? '+' : ''}${hero.amount.format()}',
                textAlign: TextAlign.end,
                maxLines: 1,
                softWrap: false,
                style: context.financeTextStyles.amountPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllocationBreakdownCard extends StatelessWidget {
  const _AllocationBreakdownCard({required this.breakdowns, super.key});

  final List<DetailAllocationBreakdown> breakdowns;

  @override
  Widget build(BuildContext context) {
    return _RowCard(
      rows: [
        for (final breakdown in breakdowns)
          AppPlainValueRow(
            key: ValueKey('detail-allocation-row-${breakdown.kind.name}'),
            label: breakdown.title,
            onTap: () => _showAllocationSheet(context, breakdown),
            child: _AllocationSummary(breakdown: breakdown),
          ),
      ],
    );
  }
}

class _AllocationSummary extends StatelessWidget {
  const _AllocationSummary({required this.breakdown});

  final DetailAllocationBreakdown breakdown;

  @override
  Widget build(BuildContext context) {
    final items = breakdown.items;
    final showNames = items.length < 3;
    final visibleItems = items.take(4).toList(growable: false);
    final hiddenCount = items.length - visibleItems.length;
    final usage = _allocationIconUsage(breakdown.kind);
    return Semantics(
      label: items.map((item) => item.title).join('、'),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          for (var index = 0; index < visibleItems.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.space8),
            Flexible(
              child: Tooltip(
                message: visibleItems[index].title,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    BusinessIcon(
                      iconRef: visibleItems[index].iconKey,
                      size: AppSpacing.space18,
                      usage: usage,
                    ),
                    if (showNames) ...[
                      const SizedBox(width: AppSpacing.space4),
                      Flexible(
                        child: Text(
                          visibleItems[index].title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.appTextStyles.formValue,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (hiddenCount > 0) ...[
            const SizedBox(width: AppSpacing.space4),
            Text('+$hiddenCount', style: context.appTextStyles.formValue),
          ],
        ],
      ),
    );
  }
}

class _RefundAdvanceCard extends StatelessWidget {
  const _RefundAdvanceCard({this.refund, this.advance});

  final DetailRefund? refund;
  final DetailAdvance? advance;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    final refund = this.refund;
    if (refund != null) {
      rows.add(
        AppPlainValueRow(
          label: '退款金额',
          value: refund.hasRefund ? null : '无退款',
          enabled: refund.hasRefund,
          onTap: refund.hasRefund
              ? () => _showChildrenSheet(
                  context,
                  title: '退款记录',
                  items: refund.items,
                )
              : null,
          child: refund.hasRefund
              ? MoneyText(
                  money: refund.refundedTotal!,
                  semantic: MoneySemantic.income,
                  style: context.appTextStyles.formValue,
                )
              : null,
        ),
      );
    }
    final advance = this.advance;
    if (advance != null) {
      rows.add(
        AppPlainValueRow(
          label: '垫付详情',
          value: advance.summaryText,
          enabled: advance.hasActivity,
          onTap: advance.hasActivity
              ? () => _showChildrenSheet(
                  context,
                  title: '垫付记录',
                  items: advance.items,
                )
              : null,
        ),
      );
    }
    return _RowCard(rows: rows);
  }
}

class _TransferAdjustmentCard extends StatelessWidget {
  const _TransferAdjustmentCard({required this.detail});

  final TransactionReadModel detail;

  @override
  Widget build(BuildContext context) {
    final fee =
        transactionTransferFee(detail) ??
        Money.zero(detail.primaryAmount.currency);
    final discount =
        transactionTransferDiscount(detail) ??
        Money.zero(detail.primaryAmount.currency);
    final actualOutflow = transactionTransferActualOutflow(detail)!;
    final colors = Theme.of(context).colorScheme;
    final financeColors = FinanceTheme.of(context);
    final baseStyle = context.appTextStyles.formSupporting;
    return _RowCard(
      rows: [
        AppPlainValueRow(
          key: const ValueKey('detail-transfer-adjustment-row'),
          label: '转账调整',
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text.rich(
              key: const ValueKey('detail-transfer-adjustment-value'),
              TextSpan(
                style: baseStyle,
                children: [
                  TextSpan(
                    text: '手续费 ',
                    style: baseStyle.copyWith(color: colors.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: fee.format(),
                    style: baseStyle.copyWith(
                      color: financeColors.expense,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextSpan(
                    text: '  ·  优惠 ',
                    style: baseStyle.copyWith(color: colors.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: discount.format(),
                    style: baseStyle.copyWith(
                      color: financeColors.income,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextSpan(
                    text: '  ·  实际扣款 ',
                    style: baseStyle.copyWith(color: colors.onSurfaceVariant),
                  ),
                  TextSpan(
                    text: actualOutflow.format(),
                    style: baseStyle.copyWith(fontWeight: FontWeight.w500),
                  ),
                ],
              ),
              maxLines: 1,
              softWrap: false,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
            ),
          ),
        ),
      ],
    );
  }
}

class _BusinessModulesCard extends StatelessWidget {
  const _BusinessModulesCard({required this.modules});

  final List<DetailBusinessModule> modules;

  @override
  Widget build(BuildContext context) {
    return _RowCard(
      rows: [
        for (final module in modules)
          switch (module) {
            DetailBusinessLinkModule() => AppPlainValueRow(
              key: ValueKey('detail-business-module-${module.key}'),
              label: module.title,
              value: module.summary,
              onTap: module.route == null
                  ? null
                  : () => context.push(module.route!),
            ),
          },
      ],
    );
  }
}

class _PrimaryMetaCard extends StatelessWidget {
  const _PrimaryMetaCard({
    required this.state,
    required this.onOccurredAtTap,
    required this.onPostedAtTap,
    required this.onAccountTap,
    required this.onNoteTap,
    required this.onBookTap,
  });

  final TransactionDetailLoaded state;
  final VoidCallback onOccurredAtTap;
  final VoidCallback onPostedAtTap;
  final ValueChanged<DetailAccountRow> onAccountTap;
  final VoidCallback onNoteTap;
  final VoidCallback onBookTap;

  @override
  Widget build(BuildContext context) {
    final note = state.noteText;
    final hasNote = note != null && note.isNotEmpty;
    final colors = Theme.of(context).colorScheme;
    return _RowCard(
      rows: [
        AppPlainValueRow(
          label: '账本',
          value: state.bookName,
          onTap: state.detail.ownership?.ownerType == 'investment'
              ? null
              : onBookTap,
        ),
        AppPlainValueRow(
          label: '交易时间',
          value: state.occurredAtText,
          onTap: onOccurredAtTap,
        ),
        AppPlainValueRow(
          label: '入账时间',
          value: state.postedAtText,
          onTap: onPostedAtTap,
        ),
        AppPlainValueRow(label: '创建时间', value: state.createdAtText),
        for (final rows in _groupAccountRows(state.accountRows))
          AppPlainValueRow(
            label: rows.first.label,
            onTap: rows.first.editPurpose == null
                ? null
                : () => onAccountTap(rows.first),
            child: AccountEndpointGroupView(
              endpoints: [
                for (final row in rows)
                  AccountEndpoint(
                    label: row.endpoint.label,
                    iconKey: row.endpoint.iconKey,
                  ),
              ],
              style: context.appTextStyles.formValue,
            ),
          ),
        AppPlainValueRow(
          label: '备注',
          value: hasNote ? note : '点击添加备注',
          valueColor: hasNote ? null : colors.onSurfaceVariant,
          onTap: onNoteTap,
        ),
      ],
    );
  }

  List<List<DetailAccountRow>> _groupAccountRows(List<DetailAccountRow> rows) {
    final groups = <List<DetailAccountRow>>[];
    for (final row in rows) {
      final existing = groups
          .where((group) => group.first.label == row.label)
          .firstOrNull;
      if (existing == null) {
        groups.add([row]);
      } else {
        existing.add(row);
      }
    }
    return groups;
  }
}

/// 标签与预算设置卡。子交易展示所属交易组的标签与预算设置。
class _TagBudgetCard extends ConsumerWidget {
  const _TagBudgetCard({required this.state, super.key});

  final TransactionDetailLoaded state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagIds = ref
        .watch(transactionTagIdsProvider(state.transactionId))
        .value;
    final tags = ref.watch(tagListProvider).value;
    final nameById = {
      for (final tag in tags ?? const <TagView>[]) tag.id: tag.name,
    };
    return _RowCard(
      rows: [
        if (tagIds != null && tags != null)
          AppPlainValueRow(
            label: '标签',
            value: tagIds.isEmpty ? '无' : null,
            valueColor: tagIds.isEmpty
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : null,
            child: tagIds.isEmpty
                ? null
                : Wrap(
                    alignment: WrapAlignment.end,
                    spacing: AppSpacing.space4,
                    runSpacing: AppSpacing.space4,
                    children: [
                      for (final id in tagIds)
                        if (nameById.containsKey(id))
                          TagBadge(name: nameById[id]!),
                    ],
                  ),
            onTap: () => _editTags(context, ref, tagIds, tags),
          ),
        if (state.showExcludeBudget)
          AppPlainSwitchRow(
            label: '不计入预算',
            enabled: state.canEditReportingFlags && !state.submitting,
            value: state.excludeBudget,
            onChanged: (next) => _toggleExcludeBudget(context, ref, next),
          ),
      ],
    );
  }

  Future<void> _editTags(
    BuildContext context,
    WidgetRef ref,
    Set<String> tagIds,
    List<TagView> tags,
  ) async {
    switch (state.behavior.canEditTags) {
      case DetailEditDenied(:final reason):
        _showMessage(context, reason);
        return;
      case DetailEditAllowed():
        break;
    }
    final result = await showTagMultiSelectSheet(
      context: context,
      tags: tags,
      selectedIds: tagIds,
      onCreate: ref
          .read(
            transactionDetailViewModelProvider(state.transactionId).notifier,
          )
          .createTag,
    );
    if (!context.mounted || result == null) return;
    final selectedIds = result.selectedTagIds;
    if (selectedIds.length == tagIds.length &&
        selectedIds.containsAll(tagIds)) {
      return;
    }
    final outcome = await ref
        .read(transactionDetailViewModelProvider(state.transactionId).notifier)
        .changeTags(selectedIds);
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome, successMessage: '标签已更新');
  }

  Future<void> _toggleExcludeBudget(
    BuildContext context,
    WidgetRef ref,
    bool next,
  ) async {
    final outcome = await ref
        .read(transactionDetailViewModelProvider(state.transactionId).notifier)
        .toggleExcludeBudget(next);
    if (!context.mounted) return;
    _handleActionOutcome(context, outcome);
  }
}

class _RowCard extends StatelessWidget {
  const _RowCard({required this.rows});

  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    return AppSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space16,
          vertical: AppSpacing.space6,
        ),
        child: AppPlainFormSection(children: rows),
      ),
    );
  }
}

BusinessIconUsage _allocationIconUsage(DetailAllocationKind kind) {
  return switch (kind) {
    DetailAllocationKind.category => BusinessIconUsage.expenseCategory,
    DetailAllocationKind.account => BusinessIconUsage.account,
  };
}

void _showAllocationSheet(
  BuildContext context,
  DetailAllocationBreakdown breakdown,
) {
  if (breakdown.items.isEmpty) return;
  final usage = _allocationIconUsage(breakdown.kind);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space16,
                0,
                AppSpacing.space16,
                AppSpacing.space8,
              ),
              child: Text(
                breakdown.title,
                style: ctx.appTextStyles.subsectionTitle,
              ),
            ),
            for (final item in breakdown.items)
              ListTile(
                leading: BusinessIcon(
                  iconRef: item.iconKey,
                  size: AppSpacing.space20,
                  usage: usage,
                ),
                title: Text(item.title),
                trailing: MoneyText(
                  money: item.amount,
                  semantic: MoneySemantic.neutral,
                  style: ctx.appTextStyles.formValueEmphasis,
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.state});

  final TransactionDetailLoaded state;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space16,
          AppSpacing.space12,
          AppSpacing.space16,
          AppSpacing.space12,
        ),
        child: Row(
          children: [
            for (var i = 0; i < state.actionButtons.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.space12),
              Expanded(
                child: _ActionButton(
                  state: state.actionButtons[i],
                  detailState: state,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({required this.state, required this.detailState});

  final DetailActionButton state;
  final TransactionDetailLoaded detailState;

  @override
  Widget build(BuildContext context) {
    final onPressed = detailState.submitting
        ? null
        : () => _handlePressed(context);
    if (state.primary) {
      return _PrimaryAction(label: state.label, onPressed: onPressed);
    }
    return _SecondaryAction(label: state.label, onPressed: onPressed);
  }

  Future<void> _handlePressed(BuildContext context) async {
    if (!state.enabled) {
      _showMessage(context, state.deniedReason ?? '当前不可操作');
      return;
    }
    switch (state.kind) {
      case DetailActionKind.refund:
        final route = state.route;
        if (route != null) {
          context.push(route);
        }
      case DetailActionKind.advance:
        final route = state.route;
        if (route != null) {
          context.push(route);
        }
      case DetailActionKind.amortizationTermination:
        final route = state.route;
        if (route != null) {
          context.push(route);
        }
      case DetailActionKind.edit:
        final route = state.route;
        if (route == null) return;
        final result = await context.push<String>(route);
        if (!context.mounted || result == null) {
          return;
        }
        context.replace('/transaction/$result');
    }
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.space48,
      child: FilledButton(onPressed: onPressed, child: Text(label)),
    );
  }
}

class _SecondaryAction extends StatelessWidget {
  const _SecondaryAction({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppSpacing.space48,
      child: OutlinedButton(onPressed: onPressed, child: Text(label)),
    );
  }
}

void _showChildrenSheet(
  BuildContext context, {
  required String title,
  required List<DetailSheetItem> items,
}) {
  if (items.isEmpty) return;
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space16,
            0,
            AppSpacing.space16,
            AppSpacing.space12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacing.space8,
                ),
                child: Text(title, style: ctx.appTextStyles.subsectionTitle),
              ),
              for (final item in items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(item.title),
                  subtitle: Text(item.occurredAtText),
                  trailing: MoneyText(
                    money: item.amount,
                    semantic: item.semantic,
                    showSign: item.showSign,
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    context.push('/transaction/${item.id}');
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

void _handleActionOutcome(
  BuildContext context,
  UiActionOutcome<void> outcome, {
  VoidCallback? success,
  String? successMessage,
}) {
  switch (outcome) {
    case UiActionSuccess<void>():
      success?.call();
      if (successMessage != null) {
        _showMessage(context, successMessage);
      }
    case UiActionFailure<void>(:final error):
      _showMessage(context, '操作失败：${error.message}');
  }
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
