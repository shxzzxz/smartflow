import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/investment/investment_query_api.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/investment_platforms_view_model.dart';

class InvestmentPlatformsPage extends ConsumerStatefulWidget {
  const InvestmentPlatformsPage({super.key, this.archived = false});

  final bool archived;

  @override
  ConsumerState<InvestmentPlatformsPage> createState() =>
      _InvestmentPlatformsPageState();
}

class _InvestmentPlatformsPageState
    extends ConsumerState<InvestmentPlatformsPage> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(investmentPlatformsViewModelProvider);
    final platforms =
        state.value
            ?.where((platform) => platform.archived == widget.archived)
            .toList() ??
        const <InvestmentPlatformSummary>[];

    return SfScaffold(
      body: SafeArea(
        child: Column(
          children: [
            SfTopAppBar(
              title: widget.archived ? '归档交易平台' : '交易平台管理',
              actions: [
                if (!widget.archived)
                  SfIconButton(
                    icon: const Icon(RemixIcons.add_line),
                    tooltip: '新建交易平台',
                    onPressed: () => context.push('/investment/platform/new'),
                  ),
                SfIconButton(
                  icon: const Icon(RemixIcons.archive_line),
                  tooltip: widget.archived ? '返回交易平台' : '归档交易平台',
                  onPressed: () => context.pushReplacement(
                    widget.archived
                        ? '/investment/platforms'
                        : '/investment/platforms/archived',
                  ),
                ),
              ],
            ),
            Expanded(
              child: state.isLoading && !state.hasValue
                  ? const SfStateView.loading()
                  : state.hasError
                  ? const SfStateView.error(
                      title: '平台读取失败',
                      message: '请重新进入页面重试。',
                    )
                  : platforms.isEmpty
                  ? SfStateView.empty(
                      icon: Icon(
                        widget.archived
                            ? RemixIcons.archive_line
                            : RemixIcons.bank_line,
                      ),
                      title: widget.archived ? '暂无归档交易平台' : '暂无交易平台',
                      message: widget.archived
                          ? '已归档的交易平台会显示在这里。'
                          : '新建交易平台后，可添加币种账户和登记持仓。',
                      action: widget.archived
                          ? null
                          : SfButton(
                              onPressed: () =>
                                  context.push('/investment/platform/new'),
                              label: '新建交易平台',
                              leading: const Icon(RemixIcons.add_line),
                              style: const SfButtonStyle.borderless(),
                            ),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.space20,
                        AppSpacing.space16,
                        AppSpacing.space20,
                        AppSpacing.space24,
                      ),
                      children: [
                        SfListSection(
                          children: [
                            for (final platform in platforms)
                              _platformRow(context, platform),
                          ],
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _platformRow(
    BuildContext context,
    InvestmentPlatformSummary platform,
  ) {
    return InkWell(
      onTap: () => context.push('/investment/platform/${platform.id}/edit'),
      child: Padding(
        padding: const EdgeInsets.only(
          left: AppSpacing.space16,
          top: AppSpacing.space8,
          right: AppSpacing.space8,
          bottom: AppSpacing.space8,
        ),
        child: Row(
          children: [
            Expanded(
              child: SfListItem(
                style: const SfListItemStyle(padding: EdgeInsets.zero),
                title: platform.name,
                description: platform.archived ? '已归档' : '点击编辑交易平台',
              ),
            ),
            SfPopupMenu.icon(
              tooltip: '${platform.name}操作',
              icon: const Icon(RemixIcons.more_line),
              items: [
                if (!platform.archived)
                  SfMenuItem.action(
                    label: '添加币种账户',
                    leading: const Icon(RemixIcons.wallet_line),
                    onPressed: () => context.push(
                      '/investment/platform/${platform.id}/account',
                    ),
                  ),
                SfMenuItem.action(
                  label: platform.archived ? '恢复' : '归档',
                  leading: Icon(
                    platform.archived
                        ? RemixIcons.inbox_unarchive_line
                        : RemixIcons.archive_line,
                  ),
                  onPressed: () => _archive(context, platform),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _archive(
    BuildContext context,
    InvestmentPlatformSummary platform,
  ) async {
    final archived = !platform.archived;
    if (archived) {
      final confirmed = await showSfConfirmDialog(
        context: context,
        title: '归档交易平台',
        description: '归档后平台及其币种账户将隐藏，之后可在归档交易平台中恢复。',
        confirmLabel: '归档',
      );
      if (!confirmed || !context.mounted) return;
    }
    final outcome = await ref
        .read(investmentPlatformsViewModelProvider.notifier)
        .archivePlatform(platform.id, archived);
    if (!context.mounted) return;
    if (outcome case UiActionFailure(:final error)) {
      showSfSnackBar(
        context: context,
        message: error.message,
        tone: SfStatusTone.danger,
      );
    }
  }
}
