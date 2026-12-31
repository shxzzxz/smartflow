import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import '../../../application/analytics/analytics_query_api.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../view_model/asset_page_view_model.dart';
import '../widget/asset_view_editor_actions.dart';

class AssetViewsPage extends ConsumerWidget {
  const AssetViewsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final views = ref.watch(assetViewsProvider);
    final busy = ref.watch(assetViewManagementViewModelProvider);
    return SfScaffold(
      body: SafeArea(
        child: Column(
          children: [
            SfTopAppBar(
              title: '管理视图',
              actions: [
                SfIconButton(
                  icon: const Icon(RemixIcons.add_line),
                  tooltip: '新增视图',
                  onPressed: busy ? null : () => _create(context),
                ),
              ],
            ),
            Expanded(
              child: views.when(
                loading: () =>
                    const Center(child: SfProgressIndicator.circular()),
                error: (error, trace) => Center(
                  child: SfButton(
                    onPressed: () => ref.invalidate(assetViewsProvider),
                    label: '视图加载失败，点击重试',
                    style: const SfButtonStyle.borderless(),
                  ),
                ),
                data: (views) => ReorderableListView.builder(
                  padding: const EdgeInsets.all(AppSpacing.space16),
                  buildDefaultDragHandles: false,
                  itemCount: views.length,
                  onReorderItem: (oldIndex, newIndex) async {
                    final outcome = await ref
                        .read(assetViewManagementViewModelProvider.notifier)
                        .reorderViews(views, oldIndex, newIndex);
                    if (context.mounted) showAssetViewFailure(context, outcome);
                  },
                  itemBuilder: (context, index) {
                    final view = views[index];
                    return Padding(
                      key: ValueKey(view.id),
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.space12,
                      ),
                      child: SfCard(
                        padding: EdgeInsets.zero,
                        child: SfListItem(
                          onTap: busy ? null : () => _edit(context, view),
                          leading: view.isBuiltin
                              ? const Icon(RemixIcons.wallet_3_line)
                              : ReorderableDelayedDragStartListener(
                                  index: index,
                                  enabled: !busy,
                                  child: const Icon(RemixIcons.draggable),
                                ),
                          title: view.name,
                          description: '${view.accountIds.length} 个账户',
                          trailing: SfPopupMenu.icon(
                            icon: const Icon(RemixIcons.more_2_fill),
                            tooltip: '视图操作',
                            items: [
                              SfMenuItem.action(
                                label: '编辑视图',
                                leading: const Icon(RemixIcons.edit_line),
                                onPressed: busy
                                    ? null
                                    : () => _edit(context, view),
                              ),
                              SfMenuItem.action(
                                label: '复制视图',
                                leading: const Icon(RemixIcons.file_copy_line),
                                onPressed: busy
                                    ? null
                                    : () => _create(context, copyFrom: view),
                              ),
                              if (!view.isBuiltin)
                                SfMenuItem.action(
                                  label: '删除视图',
                                  tone: SfActionTone.danger,
                                  leading: const Icon(
                                    RemixIcons.delete_bin_line,
                                  ),
                                  onPressed: busy
                                      ? null
                                      : () => _delete(context, ref, view),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, AssetView view) => context
      .push<String>('/assets/views/${Uri.encodeComponent(view.id)}/edit');
  Future<void> _create(BuildContext context, {AssetView? copyFrom}) async {
    final id = await context.push<String>('/assets/views/new', extra: copyFrom);
    if (id != null && context.mounted) context.pop(id);
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    AssetView view,
  ) async {
    final confirmed = await showSfConfirmDialog(
      context: context,
      title: '删除“${view.name}”？',
      description: '删除视图会移除它的展示配置，账户和交易仍可在其他视图中查看。',
      confirmLabel: '删除',
      confirmTone: SfActionTone.danger,
    );
    if (!confirmed || !context.mounted) return;
    final outcome = await ref
        .read(assetViewManagementViewModelProvider.notifier)
        .deleteView(view.id);
    if (context.mounted) showAssetViewFailure(context, outcome);
  }
}
