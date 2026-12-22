import '../../../domain/shared/financial_data/reference_rate.dart';
import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../../core/time/date_label.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import '../../../domain/credit/valobj/rate_change.dart';
import '../../../domain/credit/valobj/installment_enums.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import '../../shared/presentation/reference_rate_presentation.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/loan_calculator_presentation.dart';
import '../presentation/loan_change_presentation.dart';
import '../view_model/loan_change_state.dart';
import '../view_model/loan_change_view_model.dart';
import 'installment_field_options.dart';

class LoanChangeOperationDialog extends StatefulWidget {
  const LoanChangeOperationDialog({
    required this.state,
    required this.notifier,
    required this.kind,
    this.initial,
    super.key,
  });
  final LoanChangeState state;
  final LoanChangeViewModel notifier;
  final LoanChangeOperationKind kind;
  final LoanChangeOperation? initial;

  @override
  State<LoanChangeOperationDialog> createState() =>
      _LoanChangeOperationDialogState();
}

class _LoanChangeOperationDialogState extends State<LoanChangeOperationDialog> {
  final _formKey = GlobalKey<FormState>();
  final _number = TextEditingController();
  final _referenceRate = TextEditingController();
  final _spread = TextEditingController(text: '0');
  final _rate = TextEditingController();
  var _directRate = true;
  var _ratePeriod = InterestRatePeriod.annual;
  late DateTime _start, _end;
  String? _stageId;
  var _type = InterestRateType.lprFiveYearPlus;
  var _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final configuration = widget.state.configuration!;
    _start = configuration.borrowingDate;
    _end = configuration.calculation.periods.first.date;
    if (widget.kind == LoanChangeOperationKind.repricing &&
        widget.state.repricingStages.isNotEmpty) {
      _selectStage(widget.state.repricingStages.first.id);
    }
    if (widget.kind == LoanChangeOperationKind.interestAdjustment) {
      _number.text = '100';
    }
    switch (widget.initial) {
      case LoanPrepaymentOperation(:final reduction):
        _start = reduction.date;
        _number.text = reduction.principal.format();
      case LoanRepricingOperation(:final stageId, :final change):
        if (widget.state.repricingStages.any((stage) => stage.id == stageId)) {
          _stageId = stageId;
        }
        _end = change.effectiveDate;
        switch (change) {
          case DirectRateChange(:final rate):
            _directRate = true;
            _rate.text = formatLoanChangePercent(rate.ppm);
            _ratePeriod = rate.period;
          case ReferenceRateChange():
            _directRate = false;
            _start = change.resetDate;
            _type = change.referenceRate.type;
            _referenceRate.text = formatLoanChangePercent(
              change.referenceRate.ratePpm,
            );
            _spread.text = '${change.spreadBp}';
        }
      case LoanInterestAdjustmentOperation(:final adjustment):
        _start = adjustment.start;
        _end = adjustment.end;
        _number.text = formatLoanChangePercent(adjustment.ratioPpm);
      case null:
        break;
    }
  }

  void _selectStage(String id) {
    _stageId = id;
    final configuration = widget.state.configuration!;
    final range = configuration.terms
        .contractTerms(currency: configuration.principal.currency)
        .repaymentRange(id, configuration.borrowingDate);
    _start = range.start;
    _end = range.start;
    final stage = widget.state.repricingStages.firstWhere(
      (stage) => stage.id == id,
    );
    _type = stage.rateType.isFloating
        ? stage.rateType
        : InterestRateType.lprFiveYearPlus;
    _ratePeriod = stage.ratePeriod;
  }

  @override
  void dispose() {
    _number.dispose();
    _referenceRate.dispose();
    _spread.dispose();
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final title =
        '${widget.initial == null ? '添加' : '编辑'}${loanChangeOperationLabel(kind)}';
    return SfDialog(
      title: title,
      secondaryAction: SfDialogAction(
        label: '取消',
        onPressed: _submitting ? null : () => Navigator.of(context).pop(),
      ),
      primaryAction: SfDialogAction(
        label: _submitting ? '保存中…' : '保存',
        loading: _submitting,
        onPressed:
            _submitting ||
                (kind == LoanChangeOperationKind.repricing && _stageId == null)
            ? null
            : _submit,
      ),
      child: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: SfFormSection(
            variant: SfFormSectionVariant.plain,
            layout: SfFormLayout.vertical,
            spacing: AppSpacing.space16,
            enabled: !_submitting,
            children: [
              if (kind == LoanChangeOperationKind.prepayment) ...[
                _dateField('提前还款日', _start, (date) => _start = date),
                SfTextField(
                  label: '提前还本金',
                  key: const ValueKey('operation-principal'),
                  controller: _number,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    moneyInputFormatterFor(
                      widget.state.configuration!.principal.currency,
                    ),
                  ],
                  validator: (value) => validatePositiveMoneyText(
                    value,
                    currency: widget.state.configuration!.principal.currency,
                  ),
                ),
              ],
              if (kind == LoanChangeOperationKind.repricing) ...[
                if (_stageId == null)
                  const Text('暂无支持重定价的还款阶段，请先修改贷款配置。')
                else
                  _selectField<String>(
                    label: '所属阶段',
                    value: _stageId!,
                    options: [
                      for (final stage in widget.state.repricingStages)
                        SfSelectOption(
                          value: stage.id,
                          label:
                              '阶段 ${widget.state.configuration!.terms.stages.indexWhere((value) => value.id == stage.id) + 1} · ${loanRepaymentMethodLabel(stage.method)}',
                        ),
                    ],
                    onChanged: _selectStage,
                  ),
                _selectField<bool>(
                  label: '利率确定方式',
                  value: _directRate,
                  options: const [
                    SfSelectOption(value: true, label: '直接指定'),
                    SfSelectOption(value: false, label: '参考利率计算'),
                  ],
                  onChanged: (direct) => _directRate = direct,
                ),
                if (!_directRate)
                  _dateField('重定价日', _start, (date) => _start = date),
                _dateField('重定价生效日', _end, (date) => _end = date),
                if (_directRate) ...[
                  SfTextField(
                    label: '执行利率（%）',
                    key: const ValueKey('operation-rate'),
                    controller: _rate,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (text) =>
                        validateLoanChangePercent(text, label: '利率'),
                  ),
                  _selectField<InterestRatePeriod>(
                    label: '利率单位',
                    value: _ratePeriod,
                    options: interestRatePeriodOptions,
                    onChanged: (period) => _ratePeriod = period,
                  ),
                ],
                if (!_directRate) ...[
                  _selectField<InterestRateType>(
                    label: '参考利率类型',
                    value: _type,
                    options: [
                      for (final type in InterestRateType.referenceTypes)
                        SfSelectOption(
                          value: type,
                          label: referenceRateTypeLabel(type),
                        ),
                    ],
                    onChanged: (type) => _type = type,
                  ),
                  SfTextField(
                    label: '试算参考年利率（%）',
                    key: const ValueKey('operation-reference-rate'),
                    controller: _referenceRate,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    validator: (text) =>
                        validateLoanChangePercent(text, label: '试算参考利率'),
                  ),
                  SfTextField(
                    label: '加减基点（BP）',
                    key: const ValueKey('operation-spread'),
                    controller: _spread,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    validator: (text) =>
                        int.tryParse(text?.trim() ?? '') == null
                        ? '请输入整数基点，可为负数'
                        : null,
                  ),
                  Text(
                    '填写本次假设的参考利率，加减基点后确定执行年利率。',
                    style: context.appTextStyles.formSupporting,
                  ),
                ],
              ],
              if (kind == LoanChangeOperationKind.interestAdjustment) ...[
                _dateField('开始日期', _start, (date) => _start = date),
                _dateField('结束日期', _end, (date) => _end = date),
                SfTextField(
                  label: '利息比例（%）',
                  key: const ValueKey('operation-interest-percent'),
                  controller: _number,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: validateLoanChangePercent,
                ),
                Text(
                  '不含开始日、包含结束日。0% 免息，50% 减半，100% 不变，120% 增加 20%。',
                  style: context.appTextStyles.formSupporting,
                ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.space12),
                  child: Text(
                    _error!,
                    style: context.appTextStyles.formSupporting.copyWith(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selectField<T>({
    required String label,
    required T value,
    required List<SfSelectOption<T>> options,
    required ValueChanged<T> onChanged,
  }) => SfSelectField<T>.menu(
    label: label,
    tooltip: label,
    value: value,
    options: options,
    contentAlignment: TextAlign.start,
    onChanged: (next) => setState(() => onChanged(next)),
  );

  Widget _dateField(
    String label,
    DateTime value,
    ValueChanged<DateTime> changed,
  ) => SfSelectField<DateTime>.picker(
    label: label,
    value: value,
    valueText: formatDateLabel(value),
    showIndicator: false,
    trailing: const Icon(RemixIcons.calendar_line, size: AppSpacing.space20),
    onPick: (select) async {
      final date = await showAppDatePicker(
        context: context,
        initialDate: value,
        title: label,
      );
      if (date != null && mounted) select(date);
    },
    onChanged: (date) {
      if (date != null) setState(() => changed(date));
    },
  );

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    final notifier = widget.notifier;
    final outcome = await switch (widget.kind) {
      LoanChangeOperationKind.prepayment => notifier.savePrepayment(
        id: widget.initial?.id,
        date: _start,
        principalText: _number.text,
      ),
      LoanChangeOperationKind.repricing when _directRate =>
        notifier.saveDirectRepricing(
          id: widget.initial?.id,
          stageId: _stageId!,
          effectiveDate: _end,
          rateText: _rate.text,
          ratePeriod: _ratePeriod,
        ),
      LoanChangeOperationKind.repricing => notifier.saveRepricing(
        id: widget.initial?.id,
        stageId: _stageId!,
        resetDate: _start,
        effectiveDate: _end,
        referenceRateType: _type,
        referenceRateText: _referenceRate.text,
        spreadBpText: _spread.text,
      ),
      LoanChangeOperationKind.interestAdjustment =>
        notifier.saveInterestAdjustment(
          id: widget.initial?.id,
          start: _start,
          end: _end,
          percentText: _number.text,
        ),
    };
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    switch (outcome) {
      case UiActionSuccess<void>():
        Navigator.of(context).pop();
      case UiActionFailure<void>(:final error):
        setState(() {
          _submitting = false;
          _error = error.message;
        });
    }
  }
}
