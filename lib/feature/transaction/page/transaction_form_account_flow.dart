part of 'transaction_form_page.dart';

extension on _TransactionFormContentState {
  Widget _transferAccountFlow() {
    final form = widget.formState;
    final notifier = ref.read(_formProvider.notifier);
    final accounts = form.settlementAccounts;
    final from = _transferAccount(form, incoming: false);
    final to = _transferAccount(form, incoming: true);
    final unit = form.originalCurrency;
    final other = form.transferCurrency(incoming: true);
    final canSwap =
        from != null &&
        to != null &&
        from.id != to.id &&
        form.transferOutgoing.isEmpty &&
        form.transferIncoming.isEmpty &&
        !form.submitting;

    return ListenableBuilder(
      key: const ValueKey('transfer-account-card'),
      listenable: Listenable.merge([
        _amountController,
        _incomingController,
        _feeController,
        _discountController,
      ]),
      builder: (context, _) {
        final principal = Money.tryParse(
          _amountController.text,
          currency: unit,
        );
        final outflow = principal == null
            ? null
            : principal +
                  _adjustmentAmount(_feeController, unit) -
                  _adjustmentAmount(_discountController, unit);
        final incoming = _transferIncomingAmount(form);
        return _AccountFlow(
          first: _FlowAccountCard(
            label: '转出账户',
            accounts: accounts,
            account: from,
            accountCount: form.transferOutgoing.length,
            onChanged: notifier.setFromAccountId,
            currency: unit,
            amount: outflow,
            amountKey: const ValueKey('transfer-outflow'),
            bookingAmount: form.showTransferBookingAmounts
                ? _flowBookingAmount(unit, outflow)
                : null,
          ),
          second: _FlowAccountCard(
            key: const ValueKey('transfer-to-account-tile'),
            label: '转入账户',
            accounts: accounts,
            account: to,
            accountCount: form.transferIncoming.length,
            onChanged: notifier.setToAccountId,
            currency: other,
            amount: incoming,
            amountKey: const ValueKey('transfer-incoming-amount'),
            bookingAmount: form.showTransferBookingAmounts
                ? _flowBookingAmount(other, incoming)
                : null,
            onAmountPressed:
                unit != other &&
                    to != null &&
                    form.transferIncoming.isEmpty &&
                    !form.submitting
                ? () => _editIncomingAmount(other, incoming)
                : null,
          ),
          swapKey: const ValueKey('swap-transfer-accounts'),
          swapLabel: '互换转出和转入账户',
          onSwap: canSwap ? () => _swapTransferAccounts(from, to) : null,
        );
      },
    );
  }

  Account? _transferAccount(
    TransactionFormState form, {
    required bool incoming,
  }) {
    final id = incoming ? form.toAccountId : form.fromAccountId;
    return widget.prefill == null
        ? effectiveAccount(id, form.settlementAccounts)
        : findAccountById(id, form.settlementAccounts);
  }

  Money? _transferIncomingAmount(TransactionFormState form) {
    final unit = form.originalCurrency;
    final other = form.transferCurrency(incoming: true);
    final principal = Money.tryParse(_amountController.text, currency: unit);
    if (unit == other) return principal;
    if (_incomingController.text.isNotEmpty) {
      return Money.tryParse(_incomingController.text, currency: other);
    }
    if (principal == null ||
        _transferAccount(form, incoming: false) == null ||
        _transferAccount(form, incoming: true) == null) {
      return null;
    }
    return form.suggestTransferIncoming(principal);
  }

  void _swapTransferAccounts(Account from, Account to) {
    final form = widget.formState;
    if (from.balance.currency != to.balance.currency) {
      final incoming = _transferIncomingAmount(form);
      _transferSwap = (
        fromId: to.id,
        toId: from.id,
        principal: incoming?.format() ?? '',
        incoming: incoming == null || _incomingController.text.isNotEmpty
            ? _amountController.text
            : '',
      );
    }
    ref
        .read(_formProvider.notifier)
        .swapTransferAccounts(fromId: from.id, toId: to.id);
  }

  Widget _relationAccountFlow() {
    final form = widget.formState;
    final notifier = ref.read(_formProvider.notifier);
    final borrowing = form.mode == TransactionFormMode.borrowing;
    final unit = form.originalCurrency;
    final cash = effectiveAccount(
      borrowing ? form.toAccountId : form.fromAccountId,
      form.fundAccounts,
    );
    final relationAccounts = borrowing
        ? form.liabilityAccounts
        : form.ordinaryReceivableAccounts;
    final relation = effectiveAccount(
      borrowing ? form.liabilityAccountId : form.ordinaryReceivableAccountId,
      relationAccounts,
    );

    return ListenableBuilder(
      listenable: _amountController,
      builder: (context, _) {
        final amount = Money.tryParse(_amountController.text, currency: unit);
        final relationCard = _FlowAccountCard(
          key: const ValueKey('relation-balance-account'),
          label: borrowing ? '负债账户' : form.relationScene.receivableAccountLabel,
          accounts: relationAccounts,
          account: relation,
          onChanged: borrowing
              ? notifier.setLiabilityAccountId
              : notifier.setOrdinaryReceivableAccountId,
          currency: unit,
          amount: amount,
          bookingAmount: _flowBookingAmount(unit, amount),
        );
        final cashUnit = cash?.balance.currency ?? unit;
        final cashCard = _FlowAccountCard(
          key: const ValueKey('relation-cash-account'),
          label: form.relationScene.cashAccountLabel,
          accounts: form.fundAccounts,
          account: cash,
          onChanged: borrowing
              ? notifier.setToAccountId
              : notifier.setFromAccountId,
          currency: cashUnit,
          amount: cashUnit == unit ? amount : null,
          bookingAmount: cashUnit == unit
              ? _flowBookingAmount(unit, amount)
              : null,
          accountError: cashUnit != unit ? '请选择 ${unit.prefix} 账户' : null,
        );
        final relationFirst = borrowing != _reverseRelationAccountOrder;
        return _AccountFlow(
          first: relationFirst ? relationCard : cashCard,
          second: relationFirst ? cashCard : relationCard,
          swapKey: const ValueKey('swap-relation-accounts'),
          swapLabel: '互换账户显示顺序',
          onSwap: form.submitting ? null : _swapRelationAccountOrder,
        );
      },
    );
  }

  Widget? _flowBookingAmount(Currency currency, Money? amount) {
    final form = widget.formState;
    final base = form.bookingRates.baseCurrency;
    if (currency == base) return null;
    return BookingRateField(
      original: amount ?? Money.zero(currency),
      base: base,
      quote: form.rateDraft.quotes[currency],
      pinned: form.rateDraft.confirmed[currency],
      historical: form.rateDraft.historical.contains(currency),
      compact: true,
      onChanged: (rate) =>
          ref.read(_formProvider.notifier).setBookingRate(currency, rate),
    );
  }

  Future<void> _editIncomingAmount(Currency unit, Money? amount) async {
    final value = await showDialog<String>(
      context: context,
      builder: (context) => _FlowAmountDialog(
        label: '到账金额',
        currency: unit,
        initialText: amount?.format() ?? '',
        allowAutomatic: _incomingController.text.isNotEmpty,
        validator: (value) => validatePositiveMoneyText(value, currency: unit),
      ),
    );
    if (!mounted || value == null) return;
    syncTextControllerText(_incomingController, value);
  }

  Widget _transferAdjustment({bool discount = false}) {
    final unit = widget.formState.originalCurrency;
    final controller = discount ? _discountController : _feeController;
    final label = discount ? '优惠' : '手续费';
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final amount = _adjustmentAmount(controller, unit);
        return _QuickActionChip(
          key: ValueKey(
            discount ? 'transfer-discount-input' : 'transfer-fee-input',
          ),
          label: amount.minorUnits == 0
              ? label
              : '$label ${unit.prefix}${amount.format()}',
          emphasized: amount.minorUnits != 0,
          onTap: widget.formState.transferOutgoing.isNotEmpty
              ? null
              : () async {
                  final value = await showDialog<String>(
                    context: context,
                    builder: (context) => _FlowAmountDialog(
                      label: label,
                      currency: unit,
                      initialText: controller.text,
                      validator: (value) => discount
                          ? _validateTransferDiscountValue(
                              value,
                              currency: unit,
                              amountText: _amountController.text,
                              feeText: _feeController.text,
                            )
                          : validateOptionalNonNegativeMoneyText(
                              value,
                              currency: unit,
                            ),
                    ),
                  );
                  if (!mounted || value == null) return;
                  syncTextControllerText(controller, value);
                },
        );
      },
    );
  }
}

Money _adjustmentAmount(TextEditingController controller, Currency unit) =>
    Money.tryParse(controller.text, currency: unit) ?? Money.zero(unit);

class _AccountFlow extends StatelessWidget {
  const _AccountFlow({
    required this.first,
    required this.second,
    required this.swapKey,
    required this.swapLabel,
    this.onSwap,
  });

  final Widget first;
  final Widget second;
  final Key swapKey;
  final String swapLabel;
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AppSurface(
      variant: AppSurfaceVariant.outlined,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Equal row heights keep the divider centred as labels and errors wrap.
          IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  key: ValueKey((first.key,)),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.space12,
                      bottom: AppSpacing.space20,
                    ),
                    child: Align(child: first),
                  ),
                ),
                const AppListDivider(),
                Expanded(
                  key: ValueKey((second.key,)),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: AppSpacing.space20,
                      bottom: AppSpacing.space12,
                    ),
                    child: Align(child: second),
                  ),
                ),
              ],
            ),
          ),
          SfIconButton(
            key: swapKey,
            tooltip: swapLabel,
            onPressed: onSwap,
            icon: const Icon(Icons.swap_vert),
            style: SfIconButtonStyle.borderless(
              colors: SfButtonColors(
                tone: SfActionTone.primary,
                background: WidgetStatePropertyAll(
                  colors.surfaceContainerLowest,
                ),
              ),
              constraints: const BoxConstraints.tightFor(
                width: AppSpacing.space40,
                height: AppSpacing.space40,
              ),
              tapTargetSize: MaterialTapTargetSize.padded,
              shape: CircleBorder(
                side: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FlowAccountCard extends StatelessWidget {
  const _FlowAccountCard({
    required this.label,
    required this.accounts,
    required this.account,
    required this.onChanged,
    required this.currency,
    required this.amount,
    super.key,
    this.accountCount = 0,
    this.accountError,
    this.amountKey,
    this.bookingAmount,
    this.onAmountPressed,
  });

  final String label;
  final List<Account> accounts;
  final Account? account;
  final ValueChanged<String?> onChanged;
  final Currency currency;
  final Money? amount;
  final int accountCount;
  final String? accountError;
  final Key? amountKey;
  final Widget? bookingAmount;
  final VoidCallback? onAmountPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    return AppControlledFormField<String>(
      value: account?.id,
      onChanged: onChanged,
      validator: (value) => value == null ? '请选择$label' : accountError,
      builder: (context, _, errorText, select) {
        final amountText = Text(
          '${currency.prefix}${amount?.format() ?? '—'}',
          maxLines: 1,
          style: context.financeTextStyles.amountList.copyWith(
            color: colors.onSurface,
          ),
        );
        final error = accountError ?? errorText;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space12,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(AppRadius.radiusMd),
                      onTap: accountCount > 1
                          ? null
                          : () async {
                              final chosen = await showAccountPickerSheet(
                                context: context,
                                accounts: accounts,
                                selectedId: account?.id,
                              );
                              if (context.mounted && chosen != null) {
                                select(chosen);
                              }
                            },
                      child: Row(
                        children: [
                          BusinessIcon(
                            iconRef: account?.iconKey,
                            size: AppSpacing.space32,
                            usage: BusinessIconUsage.account,
                          ),
                          const SizedBox(width: AppSpacing.space8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(label, style: styles.formSupporting),
                                const SizedBox(height: AppSpacing.space4),
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        accountCount > 1
                                            ? '$accountCount 个账户'
                                            : account?.name ?? '选择账户',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: styles.formValueEmphasis,
                                      ),
                                    ),
                                    if (accountCount <= 1)
                                      Icon(
                                        RemixIcons.arrow_right_s_line,
                                        size: AppSpacing.space16,
                                        color: colors.onSurfaceVariant,
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space8),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          ?bookingAmount,
                          InkWell(
                            key: amountKey,
                            onTap: onAmountPressed,
                            borderRadius: BorderRadius.circular(
                              AppRadius.radiusMd,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: amountText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (error != null) _FormFieldErrorText(error),
          ],
        );
      },
    );
  }
}

class _FlowAmountDialog extends StatefulWidget {
  const _FlowAmountDialog({
    required this.label,
    required this.currency,
    required this.initialText,
    required this.validator,
    this.allowAutomatic = false,
  });

  final String label;
  final Currency currency;
  final String initialText;
  final FormFieldValidator<String> validator;
  final bool allowAutomatic;

  @override
  State<_FlowAmountDialog> createState() => _FlowAmountDialogState();
}

class _FlowAmountDialogState extends State<_FlowAmountDialog> {
  final _key = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.label}（${widget.currency.prefix}）'),
      content: Form(
        key: _key,
        child: AppPlainTextFormField(
          controller: _controller,
          autofocus: true,
          hintText: Money.zero(widget.currency).format(),
          keyboardType: TextInputType.numberWithOptions(
            decimal: widget.currency.digits > 0,
          ),
          inputFormatters: [moneyInputFormatterFor(widget.currency)],
          validator: widget.validator,
          textAlign: TextAlign.right,
          onFieldSubmitted: (_) => _confirm(),
        ),
      ),
      actions: [
        if (widget.allowAutomatic)
          SfButton(
            onPressed: () => Navigator.pop(context, ''),
            label: '使用自动金额',
            style: const SfButtonStyle.borderless(),
          ),
        SfButton(
          onPressed: () => Navigator.pop(context),
          label: '取消',
          style: const SfButtonStyle.borderless(),
        ),
        SfButton(
          onPressed: _confirm,
          label: '确认',
          style: const SfButtonStyle.borderless(),
        ),
      ],
    );
  }

  void _confirm() {
    if (_key.currentState!.validate()) {
      Navigator.pop(context, _controller.text);
    }
  }
}
