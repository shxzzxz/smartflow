import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../../application/data_management/backup/automatic_backup_models.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/settings/app_settings_row.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import '../presentation/backup_presentation.dart';
import '../view_model/backup_view_model.dart';
import 'automatic_backup_records_sheet.dart';

class AutomaticBackupSection extends ConsumerWidget {
  const AutomaticBackupSection({required this.onRestore, super.key});

  final ValueChanged<AutomaticBackupEntry> onRestore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(backupViewModelProvider);
    final notifier = ref.read(backupViewModelProvider.notifier);
    final status = page.automatic;
    final settings = status?.state.settings ?? const AutomaticBackupSettings();
    final directory = settings.directory;
    final failure = page.automaticError;
    final failureCode = failure?.code ?? status?.failure?.code;
    final failureMessage = failure?.message ?? status?.failure?.message;
    final enabled = !page.working && !page.automaticLoading && status != null;
    final interval = settings.intervalDays;
    final count = settings.maxBackups;
    final lastSuccessfulAt = status?.state.lastSuccessfulAt;
    final nextBackupAt = status?.state.nextBackupAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppFormSection(
          title: '自动备份',
          padding: EdgeInsets.zero,
          spacing: 0,
          children: [
            if (page.automaticLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.space16),
                child: LinearProgressIndicator(),
              ),
            AppSettingsSwitchRow(
              label: '开启自动备份',
              value: settings.enabled,
              enabled: enabled,
              onChanged: notifier.setAutomaticEnabled,
            ),
            AppSettingsRow(
              label: '备份规则',
              description: '每 $interval 天备份，保留最近 $count 份',
              enabled: enabled,
              onTap: () => _editRules(context, ref, settings),
              child: const Icon(RemixIcons.arrow_right_s_line),
            ),
            AppSettingsRow(
              label: '保存目录',
              description: directory?.label ?? '开启时选择保存目录',
              enabled: enabled,
              onTap: notifier.changeAutomaticDirectory,
              child: const Icon(RemixIcons.folder_line),
            ),
            AppSettingsRow(
              label: '备份记录',
              description: lastSuccessfulAt == null
                  ? '尚未完成自动备份'
                  : formatBackupTime(lastSuccessfulAt),
              enabled: !page.automaticLoading && status != null,
              onTap: () => _showRecords(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (status?.running == true) ...[
                    const SizedBox(
                      width: AppSpacing.space20,
                      height: AppSpacing.space20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                    const SizedBox(width: AppSpacing.space8),
                  ],
                  const Icon(RemixIcons.arrow_right_s_line),
                ],
              ),
            ),
            if (settings.enabled)
              AppSettingsRow(
                label: '下次备份',
                description: nextBackupAt == null
                    ? '等待首次备份'
                    : formatBackupTime(nextBackupAt),
                child: const SizedBox.shrink(),
              ),
            if (status == null && !page.automaticLoading)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.space16),
                child: SfButton(
                  onPressed: notifier.reloadAutomatic,
                  label: '重新读取设置',
                  style: const SfButtonStyle.borderless(),
                ),
              ),
          ],
        ),
        if (failureMessage != null) ...[
          const SizedBox(height: AppSpacing.space12),
          AppStatusBanner(
            message: failureMessage,
            tone: failureCode == AutomaticBackupErrorCode.cleanupFailed.code
                ? AppStatusTone.warning
                : AppStatusTone.danger,
          ),
        ],
      ],
    );
  }

  Future<void> _showRecords(BuildContext context) async {
    final entry = await showAutomaticBackupRecordsSheet(context: context);
    if (entry == null || !context.mounted) return;
    onRestore(entry);
  }

  Future<void> _editRules(
    BuildContext context,
    WidgetRef ref,
    AutomaticBackupSettings settings,
  ) async {
    final values = await showDialog<({int intervalDays, int maxBackups})>(
      context: context,
      builder: (context) => _AutomaticBackupRulesDialog(settings: settings),
    );
    if (values == null || !context.mounted) return;
    await ref
        .read(backupViewModelProvider.notifier)
        .configureAutomatic(
          intervalDays: values.intervalDays,
          maxBackups: values.maxBackups,
        );
  }
}

class _AutomaticBackupRulesDialog extends StatefulWidget {
  const _AutomaticBackupRulesDialog({required this.settings});

  final AutomaticBackupSettings settings;

  @override
  State<_AutomaticBackupRulesDialog> createState() =>
      _AutomaticBackupRulesDialogState();
}

class _AutomaticBackupRulesDialogState
    extends State<_AutomaticBackupRulesDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _days;
  late final TextEditingController _count;

  @override
  void initState() {
    super.initState();
    _days = TextEditingController(
      text: widget.settings.intervalDays.toString(),
    );
    _count = TextEditingController(text: widget.settings.maxBackups.toString());
  }

  @override
  void dispose() {
    _days.dispose();
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('自动备份规则'),
      content: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppPlainIntegerFormRow(
                label: '间隔天数',
                controller: _days,
                hintText: '7',
                validator: BackupViewModel.automaticNumberError,
              ),
              AppPlainIntegerFormRow(
                label: '保留份数',
                controller: _count,
                hintText: '10',
                validator: BackupViewModel.automaticNumberError,
              ),
            ],
          ),
        ),
      ),
      actions: [
        SfButton(
          onPressed: () => Navigator.of(context).pop(),
          label: '取消',
          style: const SfButtonStyle.borderless(),
        ),
        SfButton(
          onPressed: () {
            if (!_form.currentState!.validate()) return;
            Navigator.of(context).pop((
              intervalDays: int.parse(_days.text),
              maxBackups: int.parse(_count.text),
            ));
          },
          label: '保存',
        ),
      ],
    );
  }
}
