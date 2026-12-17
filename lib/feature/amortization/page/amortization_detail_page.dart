import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../core/money/money.dart';
import '../../../core/money/money_formatter.dart';
import '../../../core/time/date_label.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/display/app_summary_card.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/widget/action/app_swipe_action.dart';
import '../../../domain/orchestration/entity/amortization_period.dart';
import '../../../domain/orchestration/entity/amortization_plan.dart';
import '../../../domain/orchestration/valobj/amortization_enums.dart';
import 'package:smartflow/feature/shared/widget/finance/finance_activity_row.dart';
import 'package:smartflow/feature/shared/widget/finance/finance_schedule_list.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/amortization_detail_view_model.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class AmortizationDetailPage extends ConsumerWidget {
  const AmortizationDetailPage({required this.planId, super.key});

  final String planId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(amortizationDetailViewModelProvider(planId));
    return switch (asyncState) {
      AsyncData(value: final state) when state != null => AppScaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: '摊销详情',
                actions: [
                  AppPopupMenuButton(
                    icon: RemixIcons.more_2_fill,
                    tooltip: '更多',
                    items: [
                      AppPopupMenuAction(
                        label: '删除摊销计划',
                        icon: RemixIcons.delete_bin_line,
                        onPressed: () => _confirmDeletePlan(context, ref),
                      ),
                    ],
                  ),
                ],
              ),
              Expanded(child: _Body(state: state)),
            ],
          ),
        ),
      ),
      AsyncData(value: null) => const _StatusPage(child: Text('摊销计划不存在')),
      AsyncError() => const _StatusPage(child: Text('摊销计划加载失败')),
      _ => const _StatusPage(child: CircularProgressIndicator()),
    };
  }

  Future<void> _confirmDeletePlan(BuildContext context, WidgetRef ref) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('删除摊销计划'),
            content: const Text('将删除该计划及全部关联账务交易，且无法恢复。'),
            actions: [
              SfButton(
                onPressed: () => Navigator.of(context).pop(false),
                label: '取消',
                style: const SfButtonStyle.borderless(),
              ),
              SfButton(
                label: '删除',
                onPressed: () => Navigator.of(context).pop(true),
                style: const SfButtonStyle.primary(
                  colors: SfButtonDefaults.danger,
                ),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    final outcome = await ref
        .read(amortizationDetailViewModelProvider(planId).notifier)
        .deletePlan();
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess():
        Navigator.of(context).maybePop();
      case UiActionFailure(:final error):
        _showMessage(context, error.message);
    }
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.state});

  final AmortizationDetailState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final plan = state.plan;
    final canCreateRefund =
        plan.status != AmortizationStatus.terminated &&
        plan.netAmount.minorUnits > 0;
    final canTerminate = canCreateRefund;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.space16,
        AppSpacing.space6,
        AppSpacing.space16,
        AppSpacing.space24,
      ),
      children: [
        _SummaryCard(plan: plan),
        const SizedBox(height: AppSpacing.space8),
        AppSurface(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space8,
              vertical: AppSpacing.space6,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SfButton(
                    label: '配置编辑',
                    onPressed: () =>
                        context.push('/amortizations/${plan.id}/configuration'),
                    leading: const Icon(RemixIcons.settings_3_line),
                    style: SfButtonDefaults.inline,
                  ),
                ),
                const SizedBox(width: AppSpacing.space6),
                Expanded(
                  child: SfButton(
                    label: '摊销退款',
                    onPressed: canCreateRefund
                        ? () => context.push(
                            '/transaction/${plan.initialTransactionId}/refund',
                          )
                        : null,
                    leading: const Icon(RemixIcons.refund_2_line),
                    style: SfButtonDefaults.inline,
                  ),
                ),
                const SizedBox(width: AppSpacing.space6),
                Expanded(
                  child: SfButton(
                    label: '摊销终止',
                    onPressed: canTerminate
                        ? () => context.push(
                            '/transaction/${plan.initialTransactionId}'
                            '/amortization-terminate',
                          )
                        : null,
                    leading: const Icon(RemixIcons.stop_circle_line),
                    style: SfButtonDefaults.inline,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.space16),
        Text('摊销进度', style: context.appTextStyles.dateSectionTitle),
        const SizedBox(height: AppSpacing.space6),
        _Schedule(periods: plan.periods),
        const SizedBox(height: AppSpacing.space16),
        Text('摊销动态', style: context.appTextStyles.dateSectionTitle),
        const SizedBox(height: AppSpacing.space6),
        if (state.activities.isEmpty)
          const AppSurface(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.space20),
              child: Text('暂无摊销动态'),
            ),
          )
        else
          AppSurface(
            child: Column(
              children: [
                for (final activity in state.activities)
                  _ActivityEntry(
                    planId: plan.id,
                    kind: plan.kind,
                    activity: activity,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.plan});

  final AmortizationPlan plan;

  @override
  Widget build(BuildContext context) {
    return AppSummaryCard(
      title: '摊销计划',
      trailing: AppStatusBadge(
        presentation: AppStatusBadgePresentation(
          label: _statusLabel(plan.status),
          tone: _statusTone(plan.status),
        ),
      ),
      mainItems: [
        AppSummaryItem(label: '待摊金额', value: _money(plan.remainingAmount)),
        AppSummaryItem(label: '已摊销', value: _money(plan.recognizedAmount)),
        AppSummaryItem(label: '累计退款', value: _money(plan.refundedAmount)),
      ],
      supportingItems: [
        AppSummaryItem(label: '原摊销额', value: _money(plan.originalAmount)),
        AppSummaryItem(label: '净摊销额', value: _money(plan.netAmount)),
        AppSummaryItem(
          label: '首期日期',
          value: formatDateLabel(plan.firstRecognitionAt),
        ),
        AppSummaryItem(label: '摊销期数', value: '${plan.recognitionCount} 期'),
        AppSummaryItem(
          label: '期次间隔',
          value: _cadenceUnitLabel(plan.cadenceUnit),
        ),
        AppSummaryItem(label: '间隔数', value: '${plan.cadenceInterval}'),
      ],
    );
  }
}

class _Schedule extends StatelessWidget {
  const _Schedule({required this.periods});

  final List<AmortizationPeriod> periods;

  @override
  Widget build(BuildContext context) {
    return FinanceScheduleList(
      emptyMessage: '暂无摊销进度',
      items: [
        for (final period in periods)
          FinanceScheduleItem(
            id: period.id,
            periodLabel: period.sequenceNo.toString().padLeft(2, '0'),
            date: period.dueAt,
            amountLabel: _money(period.amount),
            statusLabel: _periodStatusLabel(period),
            statusTone: _periodStatusTone(period),
            onTap: period.isPosted
                ? () => context.push('/transaction/${period.transactionId}')
                : null,
          ),
      ],
    );
  }
}

class _ActivityEntry extends ConsumerWidget {
  const _ActivityEntry({
    required this.planId,
    required this.kind,
    required this.activity,
  });

  final String planId;
  final AmortizationKind kind;
  final AmortizationActivity activity;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = _ActivityRow(planKind: kind, activity: activity);
    return switch (activity.kind) {
      AmortizationActivityKind.initial => row,
      AmortizationActivityKind.refund => AppSwipeAction(
        key: ValueKey('amortization-refund-${activity.id}'),
        primaryAction: AppSwipeActionItem(
          label: '删除退款',
          icon: RemixIcons.delete_bin_6_line,
          tone: SfActionTone.danger,
          onTriggered: () => _confirmDeleteRefund(context, ref),
        ),
        child: row,
      ),
      AmortizationActivityKind.termination => AppSwipeAction(
        key: ValueKey('amortization-termination-${activity.id}'),
        primaryAction: AppSwipeActionItem(
          label: '删除摊销终止',
          icon: RemixIcons.delete_bin_6_line,
          tone: SfActionTone.danger,
          onTriggered: () => _confirmDeleteTermination(context, ref),
        ),
        child: row,
      ),
    };
  }

  Future<void> _confirmDeleteRefund(BuildContext context, WidgetRef ref) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('删除摊销退款'),
            content: const Text('删除后将移除这笔退款，并按剩余净额重新计算全部摊销期次。'),
            actions: [
              SfButton(
                onPressed: () => Navigator.of(context).pop(false),
                label: '取消',
                style: const SfButtonStyle.borderless(),
              ),
              SfButton(
                label: '删除',
                onPressed: () => Navigator.of(context).pop(true),
                style: const SfButtonStyle.primary(
                  colors: SfButtonDefaults.danger,
                ),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    final outcome = await ref
        .read(amortizationDetailViewModelProvider(planId).notifier)
        .deleteRefund(activity.refundId!);
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess():
        _showMessage(context, '摊销退款已删除');
      case UiActionFailure(:final error):
        _showMessage(context, error.message);
    }
  }

  Future<void> _confirmDeleteTermination(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final confirmed =
        await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('删除摊销终止'),
            content: const Text('删除后将移除终止确认和终止退还交易，恢复并补齐摊销期次。'),
            actions: [
              SfButton(
                onPressed: () => Navigator.of(context).pop(false),
                label: '取消',
                style: const SfButtonStyle.borderless(),
              ),
              SfButton(
                label: '删除',
                onPressed: () => Navigator.of(context).pop(true),
                style: const SfButtonStyle.primary(
                  colors: SfButtonDefaults.danger,
                ),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    final outcome = await ref
        .read(amortizationDetailViewModelProvider(planId).notifier)
        .deleteTermination();
    if (!context.mounted) return;
    switch (outcome) {
      case UiActionSuccess():
        _showMessage(context, '摊销终止已删除');
      case UiActionFailure(:final error):
        _showMessage(context, error.message);
    }
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.planKind, required this.activity});

  final AmortizationKind planKind;
  final AmortizationActivity activity;

  @override
  Widget build(BuildContext context) {
    final (label, icon, amount, supporting) = switch (activity.kind) {
      AmortizationActivityKind.initial => (
        planKind == AmortizationKind.prepaidExpense ? '摊销预付' : '摊销预收',
        RemixIcons.arrow_left_right_line,
        activity.amount,
        null,
      ),
      AmortizationActivityKind.refund => (
        '摊销退款',
        RemixIcons.refund_2_line,
        activity.amount,
        null,
      ),
      AmortizationActivityKind.termination => (
        '摊销终止',
        RemixIcons.stop_circle_line,
        activity.terminationReturnAmount +
            activity.terminationRecognitionAmount,
        '退还 ${_money(activity.terminationReturnAmount)}'
            ' · 确认 ${_money(activity.terminationRecognitionAmount)}',
      ),
    };
    return FinanceActivityRow(
      label: label,
      occurredAt: activity.occurredAt,
      amountLabel: _money(amount),
      icon: icon,
      supportingText: supporting,
      onTap: () => _open(context),
    );
  }

  void _open(BuildContext context) {
    context.push('/transaction/${activity.transactionId}');
  }
}

class _StatusPage extends StatelessWidget {
  const _StatusPage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(title: '摊销详情'),
            Expanded(child: Center(child: child)),
          ],
        ),
      ),
    );
  }
}

String _money(Money money) => formatMoney(money, style: MoneyFormatStyle.plain);

String _statusLabel(AmortizationStatus status) => switch (status) {
  AmortizationStatus.active => '进行中',
  AmortizationStatus.completed => '已完成',
  AmortizationStatus.terminated => '已终止',
};

AppStatusTone _statusTone(AmortizationStatus status) => switch (status) {
  AmortizationStatus.active => AppStatusTone.info,
  AmortizationStatus.completed => AppStatusTone.success,
  AmortizationStatus.terminated => AppStatusTone.neutral,
};

String _periodStatusLabel(AmortizationPeriod period) {
  return switch (period.status) {
    AmortizationPeriodStatus.pending => '待确认',
    AmortizationPeriodStatus.posted => '已确认',
    AmortizationPeriodStatus.zero => '零金额',
    AmortizationPeriodStatus.canceled => '已取消',
  };
}

FinanceScheduleTone _periodStatusTone(AmortizationPeriod period) {
  return switch (period.status) {
    AmortizationPeriodStatus.pending => FinanceScheduleTone.info,
    AmortizationPeriodStatus.posted => FinanceScheduleTone.success,
    AmortizationPeriodStatus.zero ||
    AmortizationPeriodStatus.canceled => FinanceScheduleTone.neutral,
  };
}

String _cadenceUnitLabel(AmortizationCadenceUnit unit) {
  return switch (unit) {
    AmortizationCadenceUnit.daily => '天',
    AmortizationCadenceUnit.monthly => '月',
    AmortizationCadenceUnit.yearly => '年',
  };
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
