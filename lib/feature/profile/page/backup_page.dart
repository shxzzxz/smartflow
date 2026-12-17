import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/data_management/backup/backup_service.dart';
import '../../../application/data_management/backup/automatic_backup_models.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/backup_view_model.dart';
import '../widget/automatic_backup_section.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class BackupPage extends ConsumerWidget {
  const BackupPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(backupViewModelProvider);
    return AppScaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(title: '数据备份', subtitle: '导出或恢复完整数据快照'),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.space16,
                  AppSpacing.space8,
                  AppSpacing.space16,
                  AppSpacing.space24,
                ),
                children: [
                  const AppStatusBanner(
                    tone: AppStatusTone.warning,
                    message: '恢复会整体替换当前数据。恢复前请先导出一份安全快照。',
                  ),
                  const SizedBox(height: AppSpacing.space16),
                  AppSurface(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.space16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '手动备份',
                            style: context.appTextStyles.sectionTitleStrong,
                          ),
                          const SizedBox(height: AppSpacing.space8),
                          Text(
                            '备份包含全部账本的业务数据、用户偏好和用户图标，保存为 ZIP 文件。',
                            style: context.appTextStyles.listSupporting
                                .copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                          const SizedBox(height: AppSpacing.space16),
                          SfButton(
                            label: '导出备份',
                            loading: state.busy,
                            onPressed: state.working
                                ? null
                                : () => ref
                                      .read(backupViewModelProvider.notifier)
                                      .export(),
                          ),
                          const SizedBox(height: AppSpacing.space8),
                          SfButton(
                            onPressed: state.working
                                ? null
                                : () => _restore(context, ref),
                            label: '选择备份并恢复',
                            leading: const Icon(RemixIcons.download_2_line),
                            style: const SfButtonStyle.outlined(),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space16),
                  AutomaticBackupSection(
                    onRestore: (entry) => _restore(context, ref, entry: entry),
                  ),
                  if (state.message != null) ...[
                    const SizedBox(height: AppSpacing.space16),
                    AppStatusBanner(
                      message: state.message!,
                      tone: AppStatusTone.success,
                    ),
                  ],
                  if (state.error != null) ...[
                    const SizedBox(height: AppSpacing.space16),
                    AppStatusBanner(
                      message: state.error!.message,
                      tone: AppStatusTone.danger,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _restore(
    BuildContext context,
    WidgetRef ref, {
    AutomaticBackupEntry? entry,
  }) async {
    final viewModel = ref.read(backupViewModelProvider.notifier);
    final prepared = entry == null
        ? await viewModel.prepareRestore()
        : await viewModel.prepareAutomaticRestore(entry);
    if (prepared is! UiActionSuccess<RestorePlan?>) {
      return;
    }
    final plan = prepared.value;
    if (plan == null) return;
    try {
      if (!context.mounted) return;
      final diff = plan.diff;
      if (diff.isNoop) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('数据完全一致，无需恢复。')));
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('确认恢复'),
          content: Text(diff.summary),
          actions: [
            SfButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              label: '取消',
              style: const SfButtonStyle.borderless(),
            ),
            SfButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              label: '整体替换',
            ),
          ],
        ),
      );
      if (confirmed == true && context.mounted) {
        await viewModel.restore(plan);
      }
    } finally {
      await plan.close();
    }
  }
}
