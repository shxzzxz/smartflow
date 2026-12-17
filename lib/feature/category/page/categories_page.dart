import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/navigation/app_header_tabs.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import '../../../application/ledger/ledger_query_api.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon_bubble.dart';
import '../../shared/provider/ledger_query_providers.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/categories_view_model.dart';
import '../widget/category_manage_sheets.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class CategoriesPage extends ConsumerWidget {
  const CategoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: AppScaffold(
        backgroundColor: colors.surface,
        body: SafeArea(
          child: Column(
            children: [
              const _CategoryHeader(),
              const Divider(height: 1),
              Expanded(
                child: TabBarView(
                  children: const [
                    _CategoryManageTab(type: AccountType.expense),
                    _CategoryManageTab(type: AccountType.income),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryHeader extends StatelessWidget {
  const _CategoryHeader();

  @override
  Widget build(BuildContext context) {
    return AppPageHeader.custom(
      titleContent: const AppHeaderTabs(labels: ['支出', '收入']),
      actions: [
        AppHeaderIconButton(
          onPressed: () => context.push('/category/new'),
          icon: RemixIcons.add_circle_line,
          tooltip: '新建分类',
        ),
      ],
    );
  }
}

class _CategoryManageTab extends ConsumerStatefulWidget {
  const _CategoryManageTab({required this.type});

  final AccountType type;

  @override
  ConsumerState<_CategoryManageTab> createState() => _CategoryManageTabState();
}

class _CategoryManageTabState extends ConsumerState<_CategoryManageTab> {
  final Set<String> _expandedIds = {};
  var _savingOrder = false;

  @override
  Widget build(BuildContext context) {
    final treeAsync = ref.watch(categoryTreeProvider(widget.type));

    return treeAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, stackTrace) => _CategoryErrorView(error: error),
      data: (nodes) {
        if (nodes.isEmpty) {
          return _EmptyCategories(type: widget.type);
        }

        return ReorderableListView.builder(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space20,
            AppSpacing.space8,
            AppSpacing.space20,
            AppSpacing.space48,
          ),
          buildDefaultDragHandles: false,
          header: _savingOrder
              ? const Padding(
                  padding: EdgeInsets.only(bottom: AppSpacing.space8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              : null,
          itemCount: nodes.length,
          onReorderItem: (oldIndex, newIndex) => _reorderCategories(
            categories: [for (final node in nodes) node.account],
            parentId: null,
            oldIndex: oldIndex,
            newIndex: newIndex,
          ),
          itemBuilder: (context, index) {
            final node = nodes[index];
            final expanded = _expandedIds.contains(node.account.id);
            return Padding(
              key: ValueKey('category-root-${node.account.id}'),
              padding: EdgeInsets.only(
                top: index == 0 ? AppSpacing.space16 : 0,
                bottom: index == nodes.length - 1 ? 0 : AppSpacing.space12,
              ),
              child: AppSurface(
                child: Column(
                  children: [
                    ReorderableDelayedDragStartListener(
                      index: index,
                      enabled: !_savingOrder,
                      child: _RootCategoryRow(
                        node: node,
                        expanded: expanded,
                        onTap: () => _openCategoryTransactions(node.account.id),
                        onToggleExpanded: () => setState(() {
                          final id = node.account.id;
                          _expandedIds.contains(id)
                              ? _expandedIds.remove(id)
                              : _expandedIds.add(id);
                        }),
                        onMore: () => _openActionSheet(node.account, nodes),
                      ),
                    ),
                    if (expanded) ...[
                      if (node.children.isNotEmpty)
                        ReorderableListView.builder(
                          key: ValueKey(
                            'category-child-order-${node.account.id}',
                          ),
                          shrinkWrap: true,
                          primary: false,
                          physics: const NeverScrollableScrollPhysics(),
                          padding: EdgeInsets.zero,
                          buildDefaultDragHandles: false,
                          itemCount: node.children.length,
                          onReorderItem: (oldIndex, newIndex) =>
                              _reorderCategories(
                                categories: node.children,
                                parentId: node.account.id,
                                oldIndex: oldIndex,
                                newIndex: newIndex,
                              ),
                          itemBuilder: (context, childIndex) {
                            final child = node.children[childIndex];
                            return ReorderableDelayedDragStartListener(
                              key: ValueKey('category-child-${child.id}'),
                              index: childIndex,
                              enabled: !_savingOrder,
                              child: _ChildCategoryRow(
                                category: child,
                                onTap: () =>
                                    _openCategoryTransactions(child.id),
                                onMore: () => _openActionSheet(child, nodes),
                              ),
                            );
                          },
                        ),
                      _AddChildRow(
                        onTap: () => _openChildForm(node.account.id),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _reorderCategories({
    required List<Account> categories,
    required String? parentId,
    required int oldIndex,
    required int newIndex,
  }) async {
    if (_savingOrder || oldIndex == newIndex) return;
    final ordered = [...categories];
    final moved = ordered.removeAt(oldIndex);
    ordered.insert(newIndex, moved);
    setState(() => _savingOrder = true);
    final outcome = await ref
        .read(categoriesViewModelProvider.notifier)
        .reorderCategories(
          type: widget.type,
          parentId: parentId,
          orderedIds: [for (final category in ordered) category.id],
        );
    if (!mounted) return;
    setState(() => _savingOrder = false);
    if (outcome case UiActionFailure(:final error)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  void _openActionSheet(Account category, List<CategoryNode> nodes) {
    final hasActiveChildren =
        category.parentId == null &&
        nodes
            .firstWhere(
              (node) => node.account.id == category.id,
              orElse: () => CategoryNode(account: category, children: const []),
            )
            .children
            .isNotEmpty;
    showCategoryActionSheet(
      context,
      ref,
      category: category,
      hasActiveChildren: hasActiveChildren,
      tree: nodes,
    );
  }

  void _openChildForm(String parentId) {
    final uri = Uri(
      path: '/category/new',
      queryParameters: {'type': widget.type.name, 'parentId': parentId},
    );
    context.push(uri.toString());
  }

  void _openCategoryTransactions(String categoryId) {
    final uri = Uri(path: '/category/$categoryId/transactions');
    context.push(uri.toString());
  }
}

class _RootCategoryRow extends StatelessWidget {
  const _RootCategoryRow({
    required this.node,
    required this.expanded,
    required this.onTap,
    required this.onToggleExpanded,
    required this.onMore,
  });

  final CategoryNode node;
  final bool expanded;
  final VoidCallback onTap;
  final VoidCallback onToggleExpanded;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = context.appTextStyles;
    final childCount = node.children.length;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space16,
          vertical: AppSpacing.space10,
        ),
        child: Row(
          children: [
            BusinessIconBubble(
              size: AppSpacing.space32,
              child: BusinessIcon(iconRef: node.account.iconKey, size: 24),
            ),
            const SizedBox(width: AppSpacing.space14),
            Expanded(
              child: Text(
                node.account.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyles.listTitle,
              ),
            ),
            const SizedBox(width: AppSpacing.space12),
            if (childCount > 0) ...[
              Text(
                '$childCount 个子分类',
                style: textStyles.listSupporting.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              SfIconButton(
                onPressed: onToggleExpanded,
                icon: AnimatedRotation(
                  turns: expanded ? 0 : -0.25,
                  duration: const Duration(milliseconds: 150),
                  child: Icon(
                    RemixIcons.arrow_down_s_line,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                tooltip: expanded ? '收起子分类' : '展开子分类',
                style: const SfIconButtonStyle.borderless(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ] else
              const SizedBox(width: AppSpacing.space8),
            const SizedBox(width: AppSpacing.space4),
            _MoreButton(onPressed: onMore),
          ],
        ),
      ),
    );
  }
}

class _ChildCategoryRow extends StatelessWidget {
  const _ChildCategoryRow({
    required this.category,
    required this.onTap,
    required this.onMore,
  });

  final Account category;
  final VoidCallback onTap;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final textStyles = context.appTextStyles;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space48,
          AppSpacing.space6,
          AppSpacing.space16,
          AppSpacing.space6,
        ),
        child: Row(
          children: [
            BusinessIconBubble(
              size: AppSpacing.space28,
              child: BusinessIcon(iconRef: category.iconKey, size: 20),
            ),
            const SizedBox(width: AppSpacing.space12),
            Expanded(
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textStyles.inputText,
              ),
            ),
            _MoreButton(onPressed: onMore),
          ],
        ),
      ),
    );
  }
}

class _AddChildRow extends StatelessWidget {
  const _AddChildRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = context.appTextStyles;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space48,
          AppSpacing.space8,
          AppSpacing.space16,
          AppSpacing.space10,
        ),
        child: Row(
          children: [
            Icon(RemixIcons.add_line, size: 20, color: colors.onSurfaceVariant),
            const SizedBox(width: AppSpacing.space12),
            Text(
              '新增子分类',
              style: textStyles.inputText.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreButton extends StatelessWidget {
  const _MoreButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SfIconButton(
      onPressed: onPressed,
      icon: Icon(
        RemixIcons.more_2_line,
        size: 20,
        color: colors.onSurfaceVariant,
      ),
      tooltip: '更多操作',
      style: const SfIconButtonStyle.borderless(
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}

class _CategoryErrorView extends StatelessWidget {
  const _CategoryErrorView({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space24),
        child: const Text('分类加载失败，请稍后重试。'),
      ),
    );
  }
}

class _EmptyCategories extends StatelessWidget {
  const _EmptyCategories({required this.type});

  final AccountType type;

  @override
  Widget build(BuildContext context) {
    final label = type == AccountType.income ? '暂无收入分类' : '暂无支出分类';

    return Center(
      child: AppEmptyState(
        icon: const Icon(RemixIcons.apps_2_line),
        title: label,
        action: SfButton(
          onPressed: () {
            final uri = Uri(
              path: '/category/new',
              queryParameters: {'type': type.name},
            );
            context.push(uri.toString());
          },
          label: '新建分类',
          leading: const Icon(RemixIcons.add_line),
        ),
      ),
    );
  }
}
