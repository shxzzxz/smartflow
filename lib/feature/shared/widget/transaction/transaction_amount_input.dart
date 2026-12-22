import 'package:flutter/material.dart';
import 'package:smartflow/core/money/currency.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/form.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/token/transaction.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';
import 'package:smartflow/feature/shared/theme/finance_theme.dart';

class TransactionAmountInput extends StatelessWidget {
  final Currency currency;
  const TransactionAmountInput({
    required this.currency,
    required this.amountController,
    required this.noteController,
    required this.semantic,
    required this.amountValidator,
    super.key,
  });

  final TextEditingController amountController;
  final TextEditingController noteController;
  final MoneySemantic semantic;
  final FormFieldValidator<String> amountValidator;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final financeColors = Theme.of(context).extension<FinanceTheme>();
    final textStyles = context.appTextStyles;
    final amountColor = switch (semantic) {
      MoneySemantic.expense => financeColors?.expense ?? colors.onSurface,
      MoneySemantic.income => financeColors?.income ?? colors.onSurface,
      _ => colors.onSurface,
    };

    return AppSurface(
      borderRadius: AppRadius.radiusXl,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppFormTokens.rowMinHeight,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space14,
            vertical: AppSpacing.space8,
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final amountStyle = context.financeTextStyles.amountHero.copyWith(
                color: amountColor,
              );
              final currencyStyle = context.financeTextStyles.amountPrimary
                  .copyWith(color: amountColor);
              return ValueListenableBuilder(
                valueListenable: amountController,
                builder: (context, value, _) {
                  final layout = _amountInputLayout(
                    context: context,
                    text: value.text,
                    amountStyle: amountStyle,
                    currencyStyle: currencyStyle,
                    currencyLabel: currency.prefix,
                    maxWidth: constraints.maxWidth,
                  );
                  return Row(
                    children: [
                      if (layout.showNote) ...[
                        Icon(
                          Icons.notes_rounded,
                          size: AppSpacing.space20,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpacing.space8),
                        Expanded(
                          child: SfTextField(
                            variant: SfFieldVariant.plain,
                            clearButtonMode: SfClearButtonMode.never,
                            key: const ValueKey('transaction-note-input'),
                            controller: noteController,
                            maxLines: 1,
                            style: SfFieldStyle(
                              textStyle: textStyles.inputText,
                            ),
                            hintText: '添加备注',
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space12),
                      ] else
                        const Spacer(),
                      Text(currency.prefix, style: currencyStyle),
                      const SizedBox(width: AppSpacing.space4),
                      SizedBox(
                        width: layout.amountWidth,
                        child: SfTextField(
                          variant: SfFieldVariant.plain,
                          key: const ValueKey('transaction-amount-input'),
                          controller: amountController,
                          readOnly: true,
                          showCursor: false,
                          contentAlignment: TextAlign.end,
                          inputFormatters: [moneyInputFormatterFor(currency)],
                          validator: amountValidator,
                          scrollPhysics: const NeverScrollableScrollPhysics(),
                          hintText: currency.digits == 0 ? '0' : '0.00',
                          style: SfFieldStyle(
                            textStyle: amountStyle,
                            hintStyle: amountStyle.copyWith(
                              color: amountColor.withValues(
                                alpha: AppFormTokens.subduedOpacity,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ),
    );
  }
}

({double amountWidth, bool showNote}) _amountInputLayout({
  required BuildContext context,
  required String text,
  required TextStyle amountStyle,
  required TextStyle currencyStyle,
  required String currencyLabel,
  required double maxWidth,
}) {
  final desiredWidth =
      _textWidth(context, text, amountStyle) + AppSpacing.space4;
  final currencyWidth = _textWidth(context, currencyLabel, currencyStyle);
  final maxAmountWidthWithNote =
      maxWidth -
      AppSpacing.space20 -
      AppSpacing.space8 -
      AppSpacing.space12 -
      AppFormTokens.rowMinHeight -
      currencyWidth -
      AppSpacing.space4;
  final showNote = desiredWidth <= maxAmountWidthWithNote;
  final maxAmountWidth = (maxWidth - currencyWidth - AppSpacing.space4)
      .clamp(0, maxWidth)
      .toDouble();
  final minAmountWidth = AppTransactionTokens.amountInputWidth
      .clamp(0, maxAmountWidth)
      .toDouble();

  return (
    amountWidth: desiredWidth.clamp(minAmountWidth, maxAmountWidth).toDouble(),
    showNote: showNote,
  );
}

double _textWidth(BuildContext context, String text, TextStyle style) {
  if (text.isEmpty) return 0;
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  return painter.width;
}
