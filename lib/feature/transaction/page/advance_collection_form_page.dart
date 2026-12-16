import 'package:smartflow/app/ledger_configuration_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/money/money.dart';
import '../../../core/money/booking_rates.dart';
import '../widget/advance_booking_rate_input.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/widget/form/plain_transaction_fields.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/transaction_form/advance/advance_form_view_model.dart';
import 'package:smartflow/feature/shared/widget/transaction/transaction_allocation_fields.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class AdvanceCollectionFormPage extends ConsumerStatefulWidget {
  const AdvanceCollectionFormPage({
    required this.advanceTransactionId,
    super.key,
  });

  final String advanceTransactionId;

  @override
  ConsumerState<AdvanceCollectionFormPage> createState() =>
      _AdvanceCollectionFormPageState();
}

class _AdvanceCollectionFormPageState
    extends ConsumerState<AdvanceCollectionFormPage> {
  final _formKey = GlobalKey<FormState>();
  late BookingRates _bookingRates = BookingRates.baseOnly(
    ref.read(ledgerBaseCurrencyProvider),
  );
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = advanceCollectionFormViewModelProvider(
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
    AdvanceCollectionFormViewModelProvider provider,
    AdvanceCollectionFormState state,
  ) {
    if (state.status == AdvanceFormStatus.notFound) {
      return const Center(child: Text('垫付不存在'));
    }
    if (state.status == AdvanceFormStatus.notEditable) {
      return const Center(child: Text('该垫付记录不可继续到账'));
    }
    return Form(
      key: _formKey,
      child: Column(
        children: [
          const AppPageHeader(title: '记一笔到账', subtitle: '将垫付到账记入资金账户'),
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
                    padding: const EdgeInsets.only(bottom: AppSpacing.space12),
                    child: Text('剩余应收：${state.outstanding!.format()}'),
                  ),
                AppFormSection(
                  title: '到账信息',
                  children: [
                    MoneyPlainFormRow(
                      label: '到账金额',
                      controller: _amountController,
                      currency: state.currency,
                      hintText: '请输入到账金额',
                      validator: (value) => validatePositiveMoneyText(
                        value,
                        currency: state.currency,
                      ),
                    ),
                    if (state.outstanding case final outstanding?)
                      AdvanceBookingRateInput(
                        outstanding: outstanding,
                        controller: _amountController,
                        closing: false,
                        onSaved: (rates) => _bookingRates = rates,
                      ),
                    DateTimePlainFormRow(
                      label: '到账时间',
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
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _amountController,
                  builder: (context, value, _) {
                    final amount =
                        (Money.tryParse(value.text, currency: state.currency) ??
                        Money.zero(state.currency));
                    return TransactionInlineAllocationColumn(
                      key: const ValueKey(
                        'advance-receipt-settlement-allocations',
                      ),
                      title: '到账账户',
                      allocations: transactionAllocationFieldValues(
                        allocations: state.settlementAllocations,
                        fallbackAccountId: state.receiveAccountId,
                        total: amount,
                        currency: state.currency,
                      ),
                      options: transactionAllocationOptionsForAccounts(
                        state.accounts,
                      ),
                      addLabel: '添加账户',
                      expectedTotal: amount,
                      onSelectOption: (context, selectedId, options) =>
                          selectTransactionAllocationAccount(
                            context,
                            accounts: state.accounts,
                            selectedAccountId: selectedId,
                            options: options,
                          ),
                      onChanged: ref
                          .read(provider.notifier)
                          .setSettlementAllocations,
                      allocationCurrency: state.currency,
                    );
                  },
                ),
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

  Future<void> _pickOccurredAt(
    DateTime occurredAt,
    ValueChanged<DateTime?> onSelected,
  ) async {
    final picked = await showAppDateTimePicker(
      context: context,
      initialDateTime: occurredAt,
      title: '选择到账时间',
    );
    if (!mounted || picked == null) return;
    onSelected(picked);
  }

  Future<void> _submit(AdvanceCollectionFormViewModelProvider provider) async {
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
