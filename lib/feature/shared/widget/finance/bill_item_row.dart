import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/list.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';

import 'package:smartflow/feature/shared/presentation/bill_item_row_presentation.dart';

import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'money_text.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

class BillItemRow extends StatelessWidget {
  const BillItemRow({required this.presentation, this.onTap, super.key});

  final BillItemRowPresentation presentation;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    return Semantics(
      button: onTap != null,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space12,
            vertical: AppSpacing.space12,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(
                presentation.leadingIcon,
                size: AppSpacing.space20,
                color: colors.primary,
              ),
              const SizedBox(width: AppSpacing.space10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      presentation.title,
                      style: styles.listTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.space2),
                    AppSupportingItems(items: presentation.supportingTexts),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space10),
              ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppListTokens.trailingMaxWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MoneyText(
                      money: presentation.amount,
                      style: context.financeTextStyles.amountList,
                      semantic: MoneySemantic.liability,
                    ),
                    const SizedBox(height: AppSpacing.space4),
                    AppStatusBadge(
                      presentation: presentation.status,
                      size: AppStatusBadgeSize.compact,
                    ),
                  ],
                ),
              ),
              if (presentation.showChevron) ...[
                const SizedBox(width: AppSpacing.space4),
                Icon(
                  RemixIcons.arrow_right_s_line,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
