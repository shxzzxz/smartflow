part of 'transaction_form_page.dart';

class _TransactionMetadataActionRow extends StatelessWidget {
  const _TransactionMetadataActionRow({
    required this.allocated,
    required this.showEntryMode,
    required this.counterpartyName,
    required this.tagNames,
    required this.onSelectCounterparty,
    required this.onSelectTags,
    required this.onToggleMode,
  });

  final bool allocated;
  final bool showEntryMode;
  final String? counterpartyName;
  final List<String> tagNames;
  final VoidCallback onSelectCounterparty;
  final VoidCallback onSelectTags;
  final VoidCallback onToggleMode;

  @override
  Widget build(BuildContext context) {
    final counterparty = counterpartyName == null
        ? _QuickActionChip(
            key: const ValueKey('transaction-counterparty-action'),
            label: '对手方',
            selected: false,
            onTap: onSelectCounterparty,
          )
        : InkWell(
            key: const ValueKey('transaction-counterparty-action'),
            onTap: onSelectCounterparty,
            borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
              child: CounterpartyBadge(name: counterpartyName!),
            ),
          );
    final tags = tagNames.isEmpty
        ? _QuickActionChip(label: '标签', selected: false, onTap: onSelectTags)
        : InkWell(
            onTap: onSelectTags,
            borderRadius: BorderRadius.circular(AppRadius.radiusMd),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.space2),
              child: Wrap(
                spacing: AppSpacing.space4,
                runSpacing: AppSpacing.space4,
                children: [for (final name in tagNames) TagBadge(name: name)],
              ),
            ),
          );
    return Row(
      key: const ValueKey('transaction-metadata-action-row'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(flex: 2, child: counterparty),
              const SizedBox(width: AppSpacing.space8),
              Expanded(
                flex: 3,
                child: Align(alignment: Alignment.centerLeft, child: tags),
              ),
            ],
          ),
        ),
        if (showEntryMode) ...[
          const SizedBox(width: AppSpacing.space8),
          _QuickActionChip(
            key: const ValueKey('toggle-transaction-entry-mode'),
            icon: RemixIcons.list_check_3,
            label: '分项',
            selected: allocated,
            onTap: onToggleMode,
          ),
        ],
      ],
    );
  }
}

String? _validateTransferDiscountValue(
  String? value, {
  required Currency currency,
  required String amountText,
  required String feeText,
}) {
  final amountError = validateOptionalNonNegativeMoneyText(
    value,
    currency: currency,
  );
  if (amountError != null) return amountError;
  final amount = Money.tryParse(amountText, currency: currency);
  final discount = Money.tryParse(value, currency: currency);
  if (amount != null &&
      discount != null &&
      discount.minorUnits > amount.minorUnits) {
    return '不能超过转账金额';
  }
  if (amount != null && discount != null) {
    final fee =
        Money.tryParse(feeText, currency: currency) ?? Money.zero(currency);
    if ((amount + fee - discount).minorUnits <= 0) {
      return '实际扣款必须大于 0';
    }
  }
  return null;
}

class _FormFieldErrorText extends StatelessWidget {
  const _FormFieldErrorText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
        left: AppSpacing.space8,
        top: AppSpacing.space4,
        bottom: AppSpacing.space4,
      ),
      child: Text(
        message,
        style: context.appTextStyles.formLabel.copyWith(
          color: Theme.of(context).colorScheme.error,
        ),
      ),
    );
  }
}
