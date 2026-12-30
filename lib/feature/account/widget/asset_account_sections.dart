import 'package:flutter/material.dart';
import '../../../core/money/money.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';
import '../../../application/ledger/ledger_query_api.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import '../presentation/account_section_presentation.dart';
import '../view_model/account_view.dart';
import 'account_list_row.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

class AccountSectionCard extends StatelessWidget {
  const AccountSectionCard({
    required this.section,
    required this.collapsed,
    required this.onToggleCollapsed,
    this.hideBalances = false,
    this.reorderIndex,
    this.valuationTotal,
    this.onAccountReorder,
    super.key,
  });
  final AccountSectionPresentation section;
  final bool collapsed;
  final bool hideBalances;
  final VoidCallback onToggleCollapsed;
  final int? reorderIndex;
  final Money? valuationTotal;
  final void Function(int, int)? onAccountReorder;

  @override
  Widget build(BuildContext context) {
    Widget header = SfSectionHeader(
      title: section.title,
      style: const SfSectionHeaderStyle(padding: EdgeInsets.zero),
      trailing: valuationTotal == null
          ? Text('—', style: context.financeTextStyles.amountList)
          : AccountAmountText(
              money: valuationTotal!,
              semantic: MoneySemantic.neutral,
              hidden: hideBalances,
              showSign: true,
            ),
    );
    if (reorderIndex != null && section.id != 'ungrouped') {
      header = ReorderableDelayedDragStartListener(
        index: reorderIndex!,
        child: header,
      );
    }
    return SfListSection.expandable(
      header: header,
      expanded: !collapsed,
      onExpandedChanged: (_) => onToggleCollapsed(),
      divider: SfListDividerMode.none,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.space16,
        vertical: AppSpacing.space4,
      ),
      children: [
        if (onAccountReorder == null)
          for (final account in section.accounts) _row(context, account)
        else
          ReorderableListView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: section.accounts.length,
            onReorderItem: onAccountReorder!,
            itemBuilder: (context, index) =>
                ReorderableDelayedDragStartListener(
                  key: ValueKey(section.accounts[index].id),
                  index: index,
                  child: _row(context, section.accounts[index]),
                ),
          ),
      ],
    );
  }

  Widget _row(BuildContext context, AccountView account) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.space4),
    child: AccountListRow(
      account: account,
      amountSemantic: account.accountType == AccountType.asset
          ? MoneySemantic.asset
          : MoneySemantic.liability,
      hideBalance: hideBalances,
      onTap: () => context.push('/account/${account.id}'),
      trailing: SizedBox.square(
        dimension: AppSpacing.space24,
        child: Icon(
          RemixIcons.arrow_right_s_line,
          size: AppSpacing.space18,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ),
  );
}
