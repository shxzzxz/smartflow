import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import 'package:smartflow/application/credit/credit_command_api.dart';
import 'package:smartflow/application/credit/credit_query_api.dart';

import '../../../core/time/date_label.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';
import 'package:smartflow/feature/shared/widget/finance/finance_activity_row.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/contract_status_presentation.dart';
import '../presentation/contract_status_validation_presentation.dart';
import '../presentation/installment_schedule_presentation.dart';
import '../presentation/installment_stage_presentation.dart';
import '../view_model/installment_detail_view_model.dart';
import '../widget/create_disbursement_transaction_dialog.dart';
import '../widget/installment_schedule_view.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class InstallmentDetailPage extends ConsumerWidget {
  const InstallmentDetailPage({required this.contractId, super.key});

  final String contractId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(
      installmentDetailViewModelProvider(contractId),
    );

    final loaded = switch (detailAsync) {
      AsyncData(value: final InstallmentDetailLoaded value) => value,
      _ => null,
    };

    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '分期详情',
              actions: [
                if (loaded != null)
                  AppPopupMenuButton(
                    icon: RemixIcons.more_2_fill,
                    tooltip: '更多',
                    items: [
                      if (loaded.installment.installmentType ==
                              InstallmentType.disbursement &&
                          loaded.installment.sourceRefId == null)
                        AppPopupMenuAction(
                          label: '补建放款交易',
                          icon: RemixIcons.add_circle_line,
                          onPressed: () =>
                              _createBorrowingTransaction(context, ref, loaded),
                        ),
                      AppPopupMenuAction(
                        label: '重定价',
                        icon: RemixIcons.percent_line,
                        onPressed: () =>
                            context.push('/installments/$contractId/repricing'),
                      ),
                      AppPopupMenuAction(
                        label: '利息调整',
                        icon: RemixIcons.equalizer_line,
                        onPressed: () => context.push(
                          '/installments/$contractId/interest-adjustments',
                        ),
                      ),
                      AppPopupMenuAction(
                        label: '删除分期',
                        icon: RemixIcons.delete_bin_line,
                        onPressed: () => _confirmDelete(context, ref),
                      ),
                    ],
                  ),
              ],
            ),
            Expanded(
              child: switch (detailAsync) {
                AsyncData(value: final InstallmentDetailLoaded loaded) => _Body(
                  loaded: loaded,
                  onValidate: () => _confirmStatusValidation(context, ref),
                  onConfirmRepricing: () => _confirmRepricing(context, ref),
                ),
                AsyncData(value: InstallmentDetailNotFound()) => const Center(
                  child: Text('分期不存在'),
                ),
                AsyncError() => const Center(child: Text('加载失败，请稍后重试')),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('删除分期'),
        content: const Text('将撤回还款记录与分期来源交易，并清除分期和还款计划。此操作不可撤销。'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            label: '删除',
            onPressed: () => Navigator.of(ctx).pop(true),
            style: const SfButtonStyle.primary(colors: SfButtonDefaults.danger),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final outcome = await ref
        .read(installmentDetailViewModelProvider(contractId).notifier)
        .deleteInstallment();
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess<void>():
        context.pop();
      case UiActionFailure<void>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('删除失败：${error.message}')));
    }
  }

  Future<void> _confirmRepricing(BuildContext context, WidgetRef ref) async {
    final outcome = await ref
        .read(installmentDetailViewModelProvider(contractId).notifier)
        .confirmRepricing();
    if (!context.mounted) return;
    if (outcome case UiActionFailure<void>(:final error)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  Future<void> _createBorrowingTransaction(
    BuildContext context,
    WidgetRef ref,
    InstallmentDetailLoaded loaded,
  ) async {
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => CreateDisbursementTransactionDialog(
        bookingRateProvider: ref
            .read(installmentDetailViewModelProvider(contractId).notifier)
            .bookingRateProvider,
        installment: loaded.installment,
        fundAccounts: loaded.fundAccounts,
        submit: ({required receiveAccountId, required occurredAt}) => ref
            .read(installmentDetailViewModelProvider(contractId).notifier)
            .createBorrowingTransaction(
              receiveAccountId: receiveAccountId,
              occurredAt: occurredAt,
            ),
      ),
    );
    if (created != true || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('放款交易已创建并关联到当前分期')));
  }

  Future<void> _confirmStatusValidation(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('校验分期状态'),
        content: const Text('将根据实际还款记录重新计算还款计划和分期状态。不会修改金额、日期、账单或交易。'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            label: '校验',
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final outcome = await ref
        .read(installmentDetailViewModelProvider(contractId).notifier)
        .validateContractStatuses();
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess<ContractStatusValidationResult>(:final value):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(contractStatusValidationMessage(value))),
        );
      case UiActionFailure<ContractStatusValidationResult>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('校验失败：${error.message}')));
    }
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.loaded,
    required this.onValidate,
    required this.onConfirmRepricing,
  });

  final InstallmentDetailLoaded loaded;
  final VoidCallback onValidate;
  final VoidCallback onConfirmRepricing;

  @override
  Widget build(BuildContext context) {
    final installment = loaded.installment;
    final scheduleItems = {
      for (final item in loaded.scheduleItems) item.schedule.id: item,
    };
    final activities = loaded.activities;
    final unconfirmedRepricingIds =
        loaded.repricing?.unconfirmedRecordIds ?? const <String>[];

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space16,
        AppSpacing.space6,
        AppSpacing.space16,
        AppSpacing.space16,
      ),
      children: [
        _Header(installment: installment, repricing: loaded.repricing),
        const SizedBox(height: AppSpacing.space8),
        _ActionBar(contract: installment, onValidate: onValidate),
        if (unconfirmedRepricingIds.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.space12),
          AppStatusBanner(
            message: '分期已执行重定价，请查看后确认',
            tone: AppStatusTone.info,
            action: SfButton(
              onPressed: loaded.confirmingRepricing ? null : onConfirmRepricing,
              label: '确认',
              style: const SfButtonStyle.borderless(),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.space12),
        Text('还款计划', style: context.appTextStyles.dateSectionTitle),
        const SizedBox(height: AppSpacing.space6),
        InstallmentScheduleView(
          items: contractScheduleItems(installment, loaded.schedules),
          rowWrapper: (context, row, child) => _ScheduleActions(
            contract: installment,
            item: scheduleItems[row.id]!,
            child: child,
          ),
        ),
        const SizedBox(height: AppSpacing.space16),
        Text('分期动态', style: context.appTextStyles.dateSectionTitle),
        const SizedBox(height: AppSpacing.space6),
        if (activities.isEmpty)
          AppSurface(
            child: const Padding(
              padding: EdgeInsets.all(AppSpacing.space20),
              child: Text('暂无分期动态'),
            ),
          )
        else
          AppSurface(
            child: Column(
              children: [
                for (var i = 0; i < activities.length; i++) ...[
                  _ContractActivityRow(
                    activity: activities[i],
                    contract: installment,
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.installment, required this.repricing});

  final InstallmentDTO installment;
  final InstallmentRepricingDTO? repricing;

  @override
  Widget build(BuildContext context) {
    final progress = installment.repaymentProgress;
    final currentRate = installmentRateOn(
      installment,
      repricing,
      DateTime.now(),
    );
    return AppSummaryCard(
      title: installment.name,
      trailing: AppStatusBadge(
        presentation: contractStatusBadgePresentation(installment.status),
      ),
      mainItems: [
        AppSummaryItem(
          label: '待还本金',
          value: progress.remainingPrincipal.format(),
        ),
        AppSummaryItem(label: '已还利息', value: progress.repaid.interest.format()),
        AppSummaryItem(label: '已还手续费', value: progress.repaid.fee.format()),
      ],
      supportingItems: [
        AppSummaryItem(
          label: '分期方式',
          value: installment.stageTerms.stages.length > 1
              ? installment.stageTerms.stages
                    .map(
                      (s) => s.terms is DefermentStage
                          ? '免还期'
                          : _methodLabel((s.terms as AmortizingStage).method),
                    )
                    .join(' → ')
              : _methodLabel(installment.stageTerms.repayments.first.method),
        ),
        AppSummaryItem(label: '本金', value: installment.principal.format()),
        AppSummaryItem(
          label: '借款日期',
          value: formatDateLabel(installment.borrowingDate),
        ),
        AppSummaryItem(
          label: '期数',
          value: '${installment.repaymentProgress.totalPeriodCount} 期',
        ),
        AppSummaryItem(
          label: '计息方式',
          value: installment.stageTerms.stages.length > 1
              ? '按各阶段条款'
              : _accrualMethodLabel(
                  installment.stageTerms.repayments.first.accrual,
                ),
        ),
        AppSummaryItem(
          label: '利率',
          value: installment.stageTerms.stages.length > 1
              ? '按各阶段条款'
              : _formatRate(currentRate?.period, currentRate?.ppm),
        ),
      ],
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.contract, required this.onValidate});

  final InstallmentDTO contract;
  final VoidCallback onValidate;

  @override
  Widget build(BuildContext context) {
    final active = contract.status == InstallmentContractStatus.active;
    return AppSurface(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space8,
          vertical: AppSpacing.space6,
        ),
        child: Row(
          children: [
            if (active) ...[
              Expanded(
                child: SfButton(
                  label: '提前还款',
                  onPressed: () =>
                      context.push('/installments/${contract.id}/repay'),
                  leading: const Icon(RemixIcons.bank_card_line),
                  style: SfButtonDefaults.inline,
                ),
              ),
              const SizedBox(width: AppSpacing.space6),
            ],
            Expanded(
              child: SfButton(
                label: '编辑分期',
                onPressed: () =>
                    context.push('/installments/${contract.id}/edit'),
                leading: const Icon(RemixIcons.edit_line),
                style: SfButtonDefaults.inline,
              ),
            ),
            const SizedBox(width: AppSpacing.space6),
            Expanded(
              child: SfButton(
                label: '校验状态',
                onPressed: onValidate,
                leading: const Icon(RemixIcons.refresh_line),
                style: SfButtonDefaults.inline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScheduleActions extends ConsumerWidget {
  const _ScheduleActions({
    required this.contract,
    required this.item,
    required this.child,
  });
  final InstallmentDTO contract;
  final InstallmentScheduleItemState item;
  final Widget child;
  InstallmentScheduleDTO get schedule => item.schedule;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = child;
    final action = item.action;
    if (action == null) return row;

    final primaryAction = switch (action) {
      InstallmentScheduleAction.skip => AppSwipeActionItem(
        label: '跳过',
        icon: RemixIcons.skip_forward_line,
        onTriggered: () => _confirmSkip(context, ref),
      ),
      InstallmentScheduleAction.restore => AppSwipeActionItem(
        label: '撤销跳过',
        icon: RemixIcons.arrow_go_back_line,
        onTriggered: () => _restore(context, ref),
      ),
    };
    return AppSwipeAction(
      key: ValueKey('installment-schedule-${schedule.id}'),
      primaryAction: primaryAction,
      child: row,
    );
  }

  Future<void> _confirmSkip(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('跳过本期'),
        content: Text('第${schedule.periodNo}期将不再进入账单，之后可以撤销跳过。'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(onPressed: () => Navigator.of(ctx).pop(true), label: '跳过'),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await _handleOutcome(
      context,
      ref
          .read(installmentDetailViewModelProvider(contract.id).notifier)
          .skipSchedule(schedule.id),
      failurePrefix: '跳过失败',
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    await _handleOutcome(
      context,
      ref
          .read(installmentDetailViewModelProvider(contract.id).notifier)
          .restoreSchedule(schedule.id),
      failurePrefix: '撤销跳过失败',
    );
  }

  Future<void> _handleOutcome(
    BuildContext context,
    Future<UiActionOutcome<void>> action, {
    required String failurePrefix,
  }) async {
    final outcome = await action;
    if (!context.mounted) return;
    if (outcome case UiActionFailure<void>(:final error)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$failurePrefix：${error.message}')),
      );
    }
  }
}

class _ContractActivityRow extends ConsumerWidget {
  const _ContractActivityRow({required this.activity, required this.contract});

  final ContractActivity activity;
  final InstallmentDTO contract;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (label, supportingText, amount, icon) = switch (activity) {
      ContractRepaymentActivity(
        :final repaymentType,
        :final principal,
        :final interest,
        :final fee,
      ) =>
        (
          _repaymentTypeLabel(repaymentType),
          '本金 ${principal.format()}'
              '${interest.minorUnits > 0 ? '  利息 ${interest.format()}' : ''}'
              '${fee.minorUnits > 0 ? '  手续费 ${fee.format()}' : ''}',
          (principal + interest + fee).format(),
          _repaymentTypeIcon(repaymentType),
        ),
      ContractRefundReductionActivity(:final principal) => (
        '退款还本',
        '本金 ${principal.format()}',
        principal.format(),
        RemixIcons.refund_2_line,
      ),
    };
    final row = FinanceActivityRow(
      label: label,
      occurredAt: activity.occurredAt,
      supportingText: supportingText,
      amountLabel: amount,
      icon: icon,
      onTap: activity.transactionId == null
          ? null
          : () => context.push('/transaction/${activity.transactionId}'),
    );
    if (activity case final ContractRepaymentActivity repayment) {
      return AppSwipeAction(
        key: ValueKey('installment-repayment-${activity.id}'),
        primaryAction: AppSwipeActionItem(
          label: '撤销',
          icon: RemixIcons.arrow_go_back_line,
          tone: SfActionTone.danger,
          onTriggered: () => _confirmRevert(context, ref, repayment),
        ),
        child: row,
      );
    }
    return row;
  }

  Future<void> _confirmRevert(
    BuildContext context,
    WidgetRef ref,
    ContractRepaymentActivity repayment,
  ) async {
    final typeLabel = _repaymentTypeLabel(repayment.repaymentType);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('撤销$typeLabel'),
        content: const Text('将删除该笔还款交易，并把对应期次状态还原为待还。'),
        actions: [
          SfButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            label: '取消',
            style: const SfButtonStyle.borderless(),
          ),
          SfButton(
            label: '撤销',
            onPressed: () => Navigator.of(ctx).pop(true),
            style: const SfButtonStyle.primary(colors: SfButtonDefaults.danger),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final outcome = await ref
        .read(installmentDetailViewModelProvider(contract.id).notifier)
        .revertRepayment(repayment.id);
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess<void>():
        break;
      case UiActionFailure<void>(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('撤销失败：${error.message}')));
    }
  }
}

String _methodLabel(InstallmentRepaymentMethod method) {
  return switch (method) {
    InstallmentRepaymentMethod.equalInstallment => '等额本息',
    InstallmentRepaymentMethod.equalPrincipal => '等额本金',
    InstallmentRepaymentMethod.interestFirst => '先息后本',
    InstallmentRepaymentMethod.flatFee => '一次性手续费',
    InstallmentRepaymentMethod.custom => '自定义',
  };
}

String _accrualMethodLabel(InterestAccrualMethod method) {
  return switch (method) {
    InterestAccrualMethod.daily => '按日计息',
    InterestAccrualMethod.monthly => '按月计息',
    InterestAccrualMethod.annual => '按年计息',
  };
}

String _repaymentTypeLabel(RepaymentType type) {
  return switch (type) {
    RepaymentType.bill => '账单还款',
    RepaymentType.installment => '分期还款',
    RepaymentType.prepayment => '提前还款',
    RepaymentType.unattributed => '未归属',
  };
}

IconData _repaymentTypeIcon(RepaymentType type) {
  return switch (type) {
    RepaymentType.bill => RemixIcons.wallet_3_line,
    RepaymentType.installment => RemixIcons.calendar_schedule_line,
    RepaymentType.prepayment => RemixIcons.arrow_up_circle_line,
    RepaymentType.unattributed => RemixIcons.question_line,
  };
}

String _formatRate(InterestRatePeriod? period, int? ppm) {
  if (period == null || ppm == null) return '—';
  final percent = (ppm / 10000).toStringAsFixed(4);
  final periodLabel = switch (period) {
    InterestRatePeriod.annual => '年',
    InterestRatePeriod.monthly => '月',
    InterestRatePeriod.daily => '日',
  };
  return '$percent% / $periodLabel';
}
