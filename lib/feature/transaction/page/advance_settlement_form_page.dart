import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../core/money/booking_rates.dart';
import '../widget/advance_booking_rate_input.dart';
import '../../../core/money/money_formatter.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/form/app_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';
import '../../../domain/ledger/valobj/ledger_enum.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/widget/form/plain_transaction_fields.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/transaction_form/advance/advance_form_view_model.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_allocation_fields.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class AdvanceSettlementFormPage extends ConsumerStatefulWidget {
  const AdvanceSettlementFormPage({
    required this.advanceTransactionId,
    super.key,
  });

  final String advanceTransactionId;

  @override
  ConsumerState<AdvanceSettlementFormPage> createState() =>
      _AdvanceSettlementFormPageState();
}

class _AdvanceSettlementFormPageState
    extends ConsumerState<AdvanceSettlementFormPage> {
  final _formKey = GlobalKey<FormState>();
  late BookingRates _bookingRates = BookingRates.baseOnly(
    ref.read(ledgerBaseCurrencyProvider),
  );
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  String? _hydratedAdvanceTransactionId;

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = advanceSettlementFormViewModelProvider(
      widget.advanceTransactionId,
    );
    final asyncState = ref.watch(provider);
    return AppScaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: switch (asyncState) {
          AsyncData(value: final state) => _buildLoaded(provider, state),
          AsyncError() => const Center(child: Text('加载失败，请稍后重试。')),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _buildLoaded(
    AdvanceSettlementFormViewModelProvider provider,
    AdvanceSettlementFormState state,
  ) {
    if (state.status == AdvanceFormStatus.notFound) {
      return const Center(child: Text('垫付不存在'));
    }
    if (state.status == AdvanceFormStatus.notEditable) {
      return const Center(child: Text('该垫付记录不可结清'));
    }
    if (_hydratedAdvanceTransactionId != widget.advanceTransactionId) {
      syncTextControllerText(
        _amountController,
        state.outstanding == null
            ? ''
            : formatMoney(state.outstanding!, style: MoneyFormatStyle.plain),
      );
      _hydratedAdvanceTransactionId = widget.advanceTransactionId;
    }
    return Form(
      key: _formKey,
      child: Column(
        children: [
          const AppPageHeader(title: '垫付结清', subtitle: '记录最后一笔到账并对账差额'),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.space16,
                AppSpacing.space8,
                AppSpacing.space16,
                AppSpacing.space24,
              ),
              children: [
                if (state.outstanding != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.space8),
                    child: Text('剩余应收：${state.outstanding!.format()}'),
                  ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _amountController,
                  builder: (context, value, _) {
                    final actual = Money.tryParse(
                      value.text,
                      currency: state.currency,
                    );
                    final outstanding = state.outstanding;
                    if (actual == null || outstanding == null) {
                      return const SizedBox.shrink();
                    }
                    final gap = actual - outstanding;
                    if (gap.minorUnits == 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(
                        bottom: AppSpacing.space12,
                      ),
                      child: Text(
                        gap.minorUnits > 0
                            ? '多收 ${gap.format()}（计入垫付补偿）'
                            : '少收 ${gap.abs().format()}（按差额分类分配计入支出）',
                      ),
                    );
                  },
                ),
                AppFormSection(
                  title: '到账信息',
                  children: [
                    MoneyPlainFormRow(
                      key: const ValueKey('advance-close-amount'),
                      label: '实收金额',
                      controller: _amountController,
                      currency: state.currency,
                      hintText: '请输入实收金额',
                      validator: (value) => validateNonNegativeMoneyText(
                        value,
                        currency: state.currency,
                      ),
                    ),
                    if (state.outstanding case final outstanding?)
                      AdvanceBookingRateInput(
                        outstanding: outstanding,
                        controller: _amountController,
                        closing: true,
                        onSaved: (rates) => _bookingRates = rates,
                      ),
                    DateTimePlainFormRow(
                      label: '结清时间',
                      dateTime: state.occurredAt,
                      value: _formatDateTime(state.occurredAt),
                      onTap: (onSelected) =>
                          _pickOccurredAt(state.occurredAt, onSelected),
                      onChanged: (value) {
                        if (value != null) {
                          ref.read(provider.notifier).setOccurredAt(value);
                        }
                      },
                    ),
                    NotePlainFormRow(controller: _noteController),
                  ],
                ),
                const SizedBox(height: AppSpacing.space14),
                _buildSettlementAllocations(provider, state),
                _buildShortfallSection(provider, state),
                const SizedBox(height: AppSpacing.space24),
                AppSubmitButton(
                  label: '保存',
                  loading: state.submitting,
                  onPressed: () => _submit(provider),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettlementAllocations(
    AdvanceSettlementFormViewModelProvider provider,
    AdvanceSettlementFormState state,
  ) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _amountController,
      builder: (context, value, _) {
        final amount =
            (Money.tryParse(value.text, currency: state.currency) ??
            Money.zero(state.currency));
        return TransactionInlineAllocationColumn(
          key: const ValueKey('advance-close-settlement-allocations'),
          title: '到账账户',
          allocations: transactionAllocationFieldValues(
            allocations: state.settlementAllocations,
            fallbackAccountId: state.receiveAccountId,
            total: amount,
            currency: state.currency,
          ),
          options: transactionAllocationOptionsForAccounts(state.accounts),
          addLabel: '添加账户',
          expectedTotal: amount,
          onSelectOption: (context, selectedId, options) =>
              selectTransactionAllocationAccount(
                context,
                accounts: state.accounts,
                selectedAccountId: selectedId,
                options: options,
              ),
          onChanged: ref.read(provider.notifier).setSettlementAllocations,
          allocationCurrency: state.currency,
        );
      },
    );
  }

  Widget _buildShortfallSection(
    AdvanceSettlementFormViewModelProvider provider,
    AdvanceSettlementFormState state,
  ) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _amountController,
      builder: (context, value, _) {
        final actual = Money.tryParse(value.text, currency: state.currency);
        final outstanding = state.outstanding;
        if (actual == null ||
            outstanding == null ||
            actual.minorUnits >= outstanding.minorUnits) {
          return const SizedBox.shrink();
        }
        final shortfall = outstanding - actual;
        final fallbackCategoryId =
            state.availableCategoryAllocations.length == 1
            ? state.availableCategoryAllocations.single.accountId
            : null;
        return Padding(
          padding: const EdgeInsets.only(top: AppSpacing.space14),
          child: Column(
            children: [
              AppPlainSwitchRow(
                key: const ValueKey('advance-close-self-borne-switch'),
                label: '自承担',
                description:
                    state.shortfallKind == AdvanceShortfallKind.selfBorne
                    ? '差额计入所选支出分类'
                    : '差额计入内置坏账损失分类',
                value: state.shortfallKind == AdvanceShortfallKind.selfBorne,
                onChanged: ref.read(provider.notifier).setSelfBorne,
              ),
              if (state.shortfallKind == AdvanceShortfallKind.selfBorne) ...[
                const SizedBox(height: AppSpacing.space8),
                TransactionAllocationAmountFields(
                  key: const ValueKey('advance-close-gap-allocations'),
                  title: '自承担分类',
                  allocations: transactionAllocationFieldValues(
                    allocations: state.gapExpenseAllocations,
                    fallbackAccountId: fallbackCategoryId,
                    total: shortfall,
                    currency: state.currency,
                  ),
                  options: transactionAllocationOptionsForAccounts(
                    state.categoryAccounts,
                  ),
                  expectedTotal: shortfall,
                  maximumByAccountId: transactionAllocationMaximums(
                    options: transactionAllocationOptionsForAccounts(
                      state.categoryAccounts,
                    ),
                    availableAllocations: state.availableCategoryAllocations,
                    currency: state.currency,
                  ),
                  onChanged: ref
                      .read(provider.notifier)
                      .setGapExpenseAllocations,
                  currency: state.currency,
                ),
              ] else
                Padding(
                  key: const ValueKey('advance-close-gap-builtin'),
                  padding: const EdgeInsets.only(top: AppSpacing.space8),
                  child: Text('计入内置分类“坏账损失” ${shortfall.format()}'),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _pickOccurredAt(
    DateTime occurredAt,
    ValueChanged<DateTime?> onSelected,
  ) async {
    final picked = await showAppDateTimePicker(
      context: context,
      initialDateTime: occurredAt,
      title: '选择结清时间',
    );
    if (!mounted || picked == null) return;
    onSelected(picked);
  }

  Future<void> _submit(AdvanceSettlementFormViewModelProvider provider) async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();
    final outcome = await ref
        .read(provider.notifier)
        .submit(
          bookingRates: _bookingRates,
          amountText: _amountController.text,
          noteText: _noteController.text,
        );
    if (!mounted) return;
    switch (outcome) {
      case SubmitSuccess():
        context.pop();
      case SubmitFailure(:final error):
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(error.message)));
    }
  }
}

String _formatDateTime(DateTime date) {
  final time =
      '${date.hour.toString().padLeft(2, '0')}:'
      '${date.minute.toString().padLeft(2, '0')}';
  return '${date.year}-${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')} $time';
}
