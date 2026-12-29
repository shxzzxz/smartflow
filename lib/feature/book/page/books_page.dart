import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/ledger/ledger_query_api.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/component.dart';
import '../../../design_system/token/radius.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/widget/shared/name_dialog.dart';
import '../../shared/provider/book_providers.dart';
import '../../shared/view_model/ui_action_outcome.dart';

class BooksPage extends ConsumerStatefulWidget {
  const BooksPage({super.key});

  @override
  ConsumerState<BooksPage> createState() => _BooksPageState();
}

class _BooksPageState extends ConsumerState<BooksPage> {
  void _showOutcome<T>(UiActionOutcome<T> outcome) {
    if (outcome case UiActionFailure<T>(:final error)) {
      showSfSnackBar(
        context: context,
        message: error.message,
        tone: SfStatusTone.danger,
      );
    }
  }

  Future<void> _editName([Book? book]) async {
    final name = await promptName(
      context,
      title: book == null ? '新增账本' : '重命名账本',
      hintText: '账本名称',
      initialText: book?.name ?? '',
    );
    if (name == null || !mounted) return;
    final vm = ref.read(bookSelectionViewModelProvider.notifier);
    if (book == null) {
      final outcome = await vm.createBook(name);
      if (mounted) _showOutcome(outcome);
    } else {
      final outcome = await vm.renameBook(book, name);
      if (mounted) _showOutcome(outcome);
    }
  }

  Future<void> _delete(Book book) async {
    final confirmed = await showSfConfirmDialog(
      context: context,
      title: '删除账本',
      description: '确定删除“${book.name}”吗？已被交易使用的账本无法删除。',
      confirmLabel: '删除',
      confirmTone: SfActionTone.danger,
    );
    if (!confirmed || !mounted) return;
    final outcome = await ref
        .read(bookSelectionViewModelProvider.notifier)
        .deleteBook(book);
    if (mounted) {
      _showOutcome(outcome);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selection = ref.watch(bookSelectionViewModelProvider);
    final submitting = selection.value?.submitting ?? false;
    return SfScaffold(
      body: SafeArea(
        child: Column(
          children: [
            SfTopAppBar(
              title: '账本管理',
              onBack: () => context.pop(),
              actions: [
                SfIconButton(
                  icon: const Icon(RemixIcons.add_line),
                  tooltip: '新增账本',
                  onPressed: submitting ? null : () => _editName(),
                ),
              ],
            ),
            Expanded(
              child: selection.when(
                loading: () =>
                    const Center(child: SfProgressIndicator.circular()),
                error: (error, stack) => Center(
                  child: SfButton(
                    onPressed: () => ref
                        .read(bookSelectionViewModelProvider.notifier)
                        .retry(),
                    label: '加载失败，点击重试',
                    style: const SfButtonStyle.borderless(),
                  ),
                ),
                data: (value) => ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space20,
                    AppSpacing.space8,
                    AppSpacing.space20,
                    AppSpacing.space48,
                  ),
                  itemCount: value.books.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.space12),
                  itemBuilder: (context, index) {
                    final book = value.books[index];
                    return _BookCard(
                      key: ValueKey(book.id),
                      book: book,
                      isCurrent: book.id == value.currentBook.id,
                      enabled: !submitting,
                      onRename: () => _editName(book),
                      onDelete: () => _delete(book),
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
}

class _BookCard extends StatelessWidget {
  const _BookCard({
    required this.book,
    required this.isCurrent,
    required this.enabled,
    required this.onRename,
    required this.onDelete,
    super.key,
  });

  final Book book;
  final bool isCurrent;
  final bool enabled;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppSurface(
      child: InkWell(
        onTap: enabled ? onRename : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space16,
            AppSpacing.space12,
            AppSpacing.space4,
            AppSpacing.space12,
          ),
          child: Row(
            children: [
              Container(
                width: AppSpacing.space32,
                height: AppSpacing.space32,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(
                    alpha: AppComponentTokens.selectedContainerOpacity,
                  ),
                  borderRadius: BorderRadius.circular(AppRadius.radiusLg),
                ),
                child: Icon(
                  RemixIcons.book_open_line,
                  size: AppSpacing.space20,
                  color: colors.primary,
                ),
              ),
              const SizedBox(width: AppSpacing.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.appTextStyles.listTitle,
                    ),
                    if (book.isBuiltin || isCurrent) ...[
                      const SizedBox(height: AppSpacing.space4),
                      Wrap(
                        spacing: AppSpacing.space6,
                        runSpacing: AppSpacing.space4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (book.isBuiltin)
                            Text(
                              '内置账本 · 不可删除',
                              style: context.appTextStyles.listSupporting,
                            ),
                          if (isCurrent)
                            const SfLabel.fromData(
                              data: SfLabelData(
                                label: '当前账本',
                                tone: SfStatusTone.primary,
                              ),
                              size: SfLabelSize.small,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              SfPopupMenu.icon(
                enabled: enabled,
                tooltip: '更多操作',
                icon: Icon(
                  RemixIcons.more_2_line,
                  size: AppSpacing.space20,
                  color: colors.onSurfaceVariant,
                ),
                items: [
                  SfMenuItem.action(label: '重命名', onPressed: onRename),
                  if (!book.isBuiltin)
                    SfMenuItem.action(
                      label: '删除',
                      tone: SfActionTone.danger,
                      onPressed: onDelete,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
