import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/data_management/backup/automatic_backup_models.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import '../presentation/backup_presentation.dart';
import '../view_model/backup_view_model.dart';

Future<AutomaticBackupEntry?> showAutomaticBackupRecordsSheet({
  required BuildContext context,
}) {
  return showModalBottomSheet<AutomaticBackupEntry>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => const _AutomaticBackupRecordsSheet(),
  );
}

class _AutomaticBackupRecordsSheet extends ConsumerWidget {
  const _AutomaticBackupRecordsSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(backupViewModelProvider);
    final status = page.automatic;
    final backups = status?.backups ?? const <AutomaticBackupEntry>[];
    final failureCode = page.automaticError?.code ?? status?.failure?.code;
    final failureMessage =
        page.automaticError?.message ?? status?.failure?.message;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space20,
          0,
          AppSpacing.space20,
          AppSpacing.space20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('自动备份记录', style: context.appTextStyles.sectionTitleStrong),
            const SizedBox(height: AppSpacing.space16),
            if (failureMessage != null) ...[
              AppStatusBanner(
                message: failureMessage,
                tone: failureCode == AutomaticBackupErrorCode.cleanupFailed.code
                    ? AppStatusTone.warning
                    : AppStatusTone.danger,
              ),
              const SizedBox(height: AppSpacing.space16),
            ],
            if (page.automaticLoading)
              const LinearProgressIndicator()
            else if (backups.isEmpty)
              const AppEmptyState(
                title: '尚无自动备份',
                layout: AppEmptyStateLayout.inline,
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: backups.length,
                  itemBuilder: (context, index) {
                    final entry = backups[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(formatBackupTime(entry.createdAt)),
                      subtitle: Text(formatBackupSize(entry.byteCount)),
                      trailing: const Icon(RemixIcons.arrow_right_s_line),
                      enabled: !page.working,
                      onTap: () => Navigator.of(context).pop(entry),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
