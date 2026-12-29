import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/account_bills_view_model.dart';
import '../widget/account_bill_list.dart';

class AccountBillsPage extends ConsumerWidget {
  const AccountBillsPage({required this.accountId, super.key});

  final String accountId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountBillsViewModelProvider(accountId));
    final canGenerateBill =
        state is AccountBillsPageLoaded && state.canGenerateBill;

    return SfScaffold(
      body: SafeArea(
        child: Column(
          children: [
            SfTopAppBar(
              title: '全部账单',
              actions: [
                if (canGenerateBill)
                  SfIconButton(
                    onPressed: () => _generateBill(context, ref),
                    icon: const Icon(RemixIcons.file_add_line),
                    tooltip: '创建账单',
                  ),
              ],
            ),
            Expanded(
              child: switch (state) {
                AccountBillsPageLoaded(:final bills) => ListView(
                  padding: const EdgeInsets.all(AppSpacing.space16),
                  children: [AccountBillList(bills: bills)],
                ),
                AccountBillsPageNotFound() => const Center(
                  child: Text('账户不存在'),
                ),
                AccountBillsPageError(:final message) => Center(
                  child: Text(message),
                ),
                AccountBillsPageLoading() => const Center(
                  child: SfProgressIndicator.circular(),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _generateBill(BuildContext context, WidgetRef ref) async {
    final selected = await showSfDatePicker(
      context: context,
      initialDate: DateTime.now(),
      granularity: SfDatePickerGranularity.month,
      title: '选择账单月份',
    );
    if (selected == null) return;
    final outcome = await ref
        .read(accountBillsViewModelProvider(accountId).notifier)
        .generateBill(selected);
    if (!context.mounted) return;
    final message = switch (outcome) {
      UiActionSuccess<void>() => '账单已生成',
      UiActionFailure<void>(:final error) => error.message,
    };
    showSfSnackBar(context: context, message: message);
  }
}
