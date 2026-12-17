import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/investment/investment_query_api.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/layout/app_list_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/menu/app_popup_menu_button.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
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

    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: widget.archived ? '归档交易平台' : '交易平台管理',
              actions: [
                if (!widget.archived)
                  AppHeaderIconButton(
                    icon: RemixIcons.add_line,
                    tooltip: '新建交易平台',
                    onPressed: () => context.push('/investment/platform/new'),
                  ),
                AppHeaderIconButton(
                  icon: RemixIcons.archive_line,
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
                  ? const Center(child: CircularProgressIndicator())
                  : state.hasError
                  ? const AppEmptyState(title: '平台读取失败', message: '请重新进入页面重试。')
                  : platforms.isEmpty
                  ? AppEmptyState(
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
                        AppListSection(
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
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(platform.name),
                subtitle: Text(platform.archived ? '已归档' : '点击编辑交易平台'),
              ),
            ),
            AppPopupMenuButton(
              tooltip: '${platform.name}操作',
              icon: RemixIcons.more_line,
              items: [
                if (!platform.archived)
                  AppPopupMenuAction(
                    label: '添加币种账户',
                    icon: RemixIcons.wallet_line,
                    onPressed: () => context.push(
                      '/investment/platform/${platform.id}/account',
                    ),
                  ),
                AppPopupMenuAction(
                  label: platform.archived ? '恢复' : '归档',
                  icon: platform.archived
                      ? RemixIcons.inbox_unarchive_line
                      : RemixIcons.archive_line,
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
      final confirmed =
          await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('归档交易平台'),
              content: const Text('归档后平台及其币种账户将隐藏，之后可在归档交易平台中恢复。'),
              actions: [
                SfButton(
                  onPressed: () => Navigator.pop(context, false),
                  label: '取消',
                  style: const SfButtonStyle.borderless(),
                ),
                SfButton(
                  onPressed: () => Navigator.pop(context, true),
                  label: '归档',
                  style: const SfButtonStyle.borderless(),
                ),
              ],
            ),
          ) ??
          false;
      if (!confirmed || !context.mounted) return;
    }
    final outcome = await ref
        .read(investmentPlatformsViewModelProvider.notifier)
        .archivePlatform(platform.id, archived);
    if (!context.mounted) return;
    if (outcome case UiActionFailure(:final error)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}
