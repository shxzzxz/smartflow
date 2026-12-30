import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/list.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

import 'package:smartflow/feature/shared/presentation/finance_summary_row_presentation.dart';

import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';

import 'finance_supporting_labels.dart';
import 'money_text.dart';

class FinanceSummaryRow extends StatelessWidget {
  const FinanceSummaryRow({
    required this.presentation,
    required this.onTap,
    super.key,
  });

  final FinanceSummaryRowPresentation presentation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    return Semantics(
      button: true,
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
                    const SizedBox(height: AppSpacing.space4),
                    FinanceSupportingLabels(
                      items: presentation.supportingTexts,
                    ),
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
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: presentation.amountLabel == null
                          ? MoneyText(
                              money: presentation.amount,
                              style: context.financeTextStyles.amountList,
                              semantic: MoneySemantic.liability,
                            )
                          : Text(
                              presentation.amountLabel!,
                              style: context.financeTextStyles.amountList,
                            ),
                    ),
                    const SizedBox(height: AppSpacing.space4),
                    SfLabel.fromData(
                      data: presentation.status,
                      size: SfLabelSize.small,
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
