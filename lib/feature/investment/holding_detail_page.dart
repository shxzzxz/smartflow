import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../design_system/token/spacing.dart';
import '../../design_system/theme/app_text_styles.dart';
import '../../design_system/widget/app_detail_summary_card.dart';
import '../../design_system/widget/app_empty_state.dart';
import '../../design_system/widget/app_inline_action_button.dart';
import '../../design_system/widget/app_plain_form_field.dart';
import '../../design_system/widget/app_page_header.dart';
import '../../design_system/widget/app_scaffold.dart';
import '../../design_system/widget/app_status_badge.dart';
import '../../design_system/widget/app_status_banner.dart';
import '../../design_system/widget/app_surface.dart';
import 'investment_activity_form_page.dart';
import 'investment_detail_widgets.dart';
import 'investment_view_model.dart';

class HoldingDetailPage extends ConsumerWidget {
  const HoldingDetailPage({
    required this.account,
    required this.holding,
    this.initial,
    super.key,
  });
  final String account;
  final HoldingKey holding;
  final PricedHolding? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = (account: account, holding: holding);
    final activities = ref.watch(holdingActivitiesProvider(scope));
    final data = ref.watch(investmentAccountProvider(account)).asData?.value;
    final position = data?.portfolio.holdings[holding];
    final historical = position != null && !data!.portfolio.isCurrent(holding);
    final pricing = position != null && !historical
        ? ref.watch(pricingProvider(scope))
        : null;
    final product = data?.products[holding.product] ?? initial?.product;
    final row = position != null && product != null
        ? pricing?.value?.rows.firstOrNull ??
              priceHolding(holding, position, product)
        : data == null
        ? initial
        : null;
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '持仓详情',
              actions: [
                if (product != null && data != null && !data.archived)
                  AppHeaderIconButton(
                    icon: RemixIcons.edit_line,
                    tooltip: '编辑产品资料',
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => _EditProductDialog(
                        account: account,
                        product: product,
                      ),
                    ),
                  ),
                if (pricing != null)
                  AppHeaderIconButton(
                    icon: RemixIcons.refresh_line,
                    tooltip: '刷新报价',
                    onPressed: pricing.refreshing
                        ? null
                        : ref.read(pricingProvider(scope).notifier).refresh,
                  ),
              ],
            ),
            if (pricing?.refreshing == true) const LinearProgressIndicator(),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space12,
                  AppSpacing.space8,
                  AppSpacing.space12,
                  AppSpacing.space20,
                ),
                children: [
                  if (row == null)
                    const AppSurface(child: AppEmptyState(title: '暂无持仓'))
                  else
                    _HoldingSummary(row: row, historical: historical),
                  if (pricing?.failed == true) ...[
                    const SizedBox(height: AppSpacing.space12),
                    const AppStatusBanner(
                      message: '报价未更新，请以标注的报价时间为准',
                      tone: AppStatusBannerTone.warning,
                    ),
                  ],
                  if (product != null && data != null && !data.archived) ...[
                    const SizedBox(height: AppSpacing.space12),
                    AppSurface(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.space8,
                          vertical: AppSpacing.space6,
                        ),
                        child: LayoutBuilder(
                          builder: (context, constraints) => Wrap(
                            spacing: AppSpacing.space6,
                            runSpacing: AppSpacing.space6,
                            children: [
                              for (final kind in [
                                InvestmentKind.buy,
                                if ((position?.quantity ?? 0) > 0)
                                  InvestmentKind.sell,
                                InvestmentKind.dividend,
                                if (!holding.venue.isFund) ...[
                                  InvestmentKind.rights,
                                  InvestmentKind.bonus,
                                ],
                                InvestmentKind.holdingFee,
                              ])
                                SizedBox(
                                  width:
                                      (constraints.maxWidth -
                                          AppSpacing.space6) /
                                      2,
                                  child: AppInlineActionButton(
                                    icon: investmentActivityIcon(kind),
                                    label: switch (kind) {
                                      InvestmentKind.dividend => '分红',
                                      InvestmentKind.rights => '配股',
                                      InvestmentKind.holdingFee => '税费',
                                      _ => holding.venue.operationLabel(kind),
                                    },
                                    onPressed: () =>
                                        _openOperation(context, data, kind),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.space16),
                  Text('投资动态', style: context.appTextStyles.dateSectionTitle),
                  const SizedBox(height: AppSpacing.space6),
                  activities.when(
                    data: (events) => AppSurface(
                      child: events.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(AppSpacing.space20),
                              child: Text('暂无投资动态'),
                            )
                          : Column(
                              children: [
                                for (final event in events)
                                  InvestmentActivityRow(
                                    key: ValueKey(event.id),
                                    event: event,
                                    onTap: data == null || data.archived
                                        ? null
                                        : () => _openOperation(
                                            context,
                                            data,
                                            event.kind,
                                            previous: event,
                                          ),
                                    onRemove: data == null || data.archived
                                        ? null
                                        : () => _remove(context, ref, event),
                                  ),
                              ],
                            ),
                    ),
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => const AppStatusBanner(
                      message: '投资动态加载失败',
                      tone: AppStatusBannerTone.danger,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openOperation(
    BuildContext context,
    InvestmentAccountData data,
    InvestmentKind kind, {
    InvestmentEvent? previous,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => InvestmentActivityFormPage.forHolding(
        account: account,
        data: data,
        holding: holding,
        initialKind: kind,
        previous: previous,
      ),
    ),
  );

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    InvestmentEvent event,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('删除这笔${event.venue.operationLabel(event.kind)}？'),
        content: const Text('持仓成本和关联账务将同步重算。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(c).colorScheme.error,
            ),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (!context.mounted || confirmed != true) return;
    try {
      await ref.read(investmentActionsProvider).remove(account, event);
    } on Exception catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e is FormatException ? e.message : '删除失败，请稍后重试'),
          ),
        );
      }
    }
  }
}

class _EditProductDialog extends ConsumerStatefulWidget {
  const _EditProductDialog({required this.account, required this.product});
  final String account;
  final InvestmentProduct product;

  @override
  ConsumerState<_EditProductDialog> createState() => _EditProductDialogState();
}

class _EditProductDialogState extends ConsumerState<_EditProductDialog> {
  late final name = TextEditingController(text: widget.product.name);
  late final code = TextEditingController(text: widget.product.code);
  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    code.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !saving,
    child: AlertDialog(
      scrollable: true,
      title: const Text('编辑产品资料'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppPlainTextFormRow(
            label: '产品名称',
            controller: name,
            enabled: !saving,
          ),
          AppPlainTextFormRow(
            label: '产品代码',
            controller: code,
            requiredIndicator: true,
            enabled: !saving,
          ),
          if (error case final message?)
            AppStatusBanner(message: message, tone: AppStatusBannerTone.danger),
        ],
      ),
      actions: [
        TextButton(
          onPressed: saving ? null : () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(onPressed: saving ? null : _save, child: const Text('保存')),
      ],
    ),
  );

  Future<void> _save() async {
    setState(() => saving = true);
    try {
      await ref
          .read(investmentActionsProvider)
          .editProduct(widget.account, widget.product, name.text, code.text);
      if (mounted) Navigator.pop(context);
    } on Exception catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = e is FormatException ? e.message : '保存失败，请稍后重试';
        });
      }
    }
  }
}

class _HoldingSummary extends StatelessWidget {
  const _HoldingSummary({required this.row, required this.historical});
  final PricedHolding row;
  final bool historical;

  @override
  Widget build(BuildContext context) => AppDetailSummaryCard(
    title: row.product.name,
    headerTrailing: AppStatusBadge(
      presentation: AppStatusBadgePresentation(
        label: historical ? '无当前持仓' : row.key.venue.label,
        tone: AppStatusTone.neutral,
      ),
    ),
    mainItems: [
      AppDetailSummaryCardItem(
        label: '当前市值',
        value: row.value == null ? '—' : '¥${row.value!.format()}',
      ),
      AppDetailSummaryCardItem(
        label: '当前价格',
        value: row.quote == null ? '暂无报价' : '¥${row.quote!.price}',
      ),
      AppDetailSummaryCardItem(
        label: '持有收益',
        value: row.holdingGain == null ? '—' : '¥${row.holdingGain!.format()}',
      ),
      AppDetailSummaryCardItem(
        label: '持仓成本',
        value: investmentAmount(row.holding.cost),
      ),
      AppDetailSummaryCardItem(
        label: '成本价',
        value: row.holding.unitCost == null ? '—' : '¥${row.holding.unitCost}',
      ),
      AppDetailSummaryCardItem(label: '持有数量', value: holdingQuantity(row)),
    ],
    supportingItems: [
      AppDetailSummaryCardItem(
        label: '产品代码',
        value: row.product.code.isEmpty ? '—' : row.product.code,
      ),
      AppDetailSummaryCardItem(
        label: '报价来源',
        value: row.quote == null
            ? '—'
            : '${row.quote!.source} · ${row.quote!.basis.label}',
        maxLines: 2,
      ),
      AppDetailSummaryCardItem(
        label: '报价时间',
        value: row.quote == null ? '—' : quoteDate(row.quote!),
        span: 2,
      ),
    ],
  );
}
