import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../core/money/money.dart';
import '../../core/time/date_label.dart';
import '../../design_system/token/spacing.dart';
import '../../design_system/widget/app_choice_chip_group.dart';
import '../../design_system/widget/app_form_section.dart';
import '../../design_system/widget/app_page_header.dart';
import '../../design_system/widget/app_plain_form_field.dart';
import '../../design_system/widget/app_popup_menu_button.dart';
import '../../design_system/widget/app_scaffold.dart';
import '../../design_system/widget/app_status_banner.dart';
import 'investment_amounts.dart';
import 'investment_view_model.dart';

class NewHoldingPage extends ConsumerWidget {
  const NewHoldingPage({required this.account, super.key});
  final String account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(investmentAccountProvider(account));
    final data = state.asData?.value;
    if (data != null && !data.archived) {
      return InvestmentActivityFormPage._newHolding(
        account: account,
        data: data,
      );
    }
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(title: '新增持仓'),
            Expanded(
              child: Center(
                child: data?.archived == true
                    ? const Text('投资账户已归档')
                    : state.hasError
                    ? const Text('投资账户加载失败')
                    : const CircularProgressIndicator(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InvestmentActivityFormPage extends ConsumerStatefulWidget {
  const InvestmentActivityFormPage.forHolding({
    required this.account,
    required this.data,
    required HoldingKey this.holding,
    required this.initialKind,
    this.previous,
    super.key,
  });
  const InvestmentActivityFormPage._newHolding({
    required this.account,
    required this.data,
  }) : holding = null,
       previous = null,
       initialKind = InvestmentKind.opening;
  final String account;
  final InvestmentAccountData data;
  final InvestmentEvent? previous;
  final HoldingKey? holding;
  final InvestmentKind initialKind;
  @override
  ConsumerState<InvestmentActivityFormPage> createState() =>
      _InvestmentFormState();
}

class _InvestmentFormState extends ConsumerState<InvestmentActivityFormPage> {
  InvestmentKind get kind => widget.initialKind;
  late InvestmentVenue venue;
  late DateTime time;
  final name = TextEditingController(),
      code = TextEditingController(),
      qty = TextEditingController(),
      amount = TextEditingController(),
      unitPrice = TextEditingController(),
      fee = TextEditingController(),
      note = TextEditingController();
  String? error;
  bool saving = false;
  Timer? _debounce;
  int _revision = 0;
  bool _nameEdited = false;
  void _scheduleLookup() {
    final revision = ++_revision;
    _debounce?.cancel();
    final value = code.text.trim(), category = venue;
    if (widget.holding != null || _nameEdited || value.isEmpty) {
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      try {
        final found = await ref
            .read(investmentActionsProvider)
            .lookupProductName(category, value);
        if (mounted &&
            revision == _revision &&
            !_nameEdited &&
            found != null &&
            code.text.trim() == value &&
            venue == category) {
          name.text = found;
        }
      } on Exception {
        /* Manual entry remains available. */
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final e = widget.previous;
    venue = widget.holding?.venue ?? InvestmentVenue.mainland;
    time = e?.time ?? DateTime.now();
    qty.text = e == null ? '' : formatQuantity(e.quantity);
    amount.text = e == null ? '' : Money(minorUnits: e.amount).format();
    fee.text = e == null ? '' : Money(minorUnits: e.fee).format();
    note.text = e?.note ?? '';
  }

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [name, code, qty, amount, unitPrice, fee, note]) {
      c.dispose();
    }
    super.dispose();
  }

  final _formKey = GlobalKey<FormState>();

  InvestmentAmounts? _preview() {
    final inputs = [qty, amount, unitPrice];
    if (!kind.usesTradeTerms ||
        inputs.every((c) => c.text.trim().isEmpty) ||
        inputs.every((c) => c.text.trim().isNotEmpty)) {
      return null;
    }
    try {
      return resolveInvestmentAmounts(
        quantity: qty.text,
        total: amount.text,
        unitPrice: unitPrice.text,
        opening: kind == InvestmentKind.opening,
      );
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final holding = widget.holding;
    final product = widget.data.products[holding?.product];
    final opening = kind == InvestmentKind.opening;
    final preview = _preview();
    final dividend = kind == InvestmentKind.dividend;
    final standaloneFee = kind == InvestmentKind.holdingFee;
    final gross = dividend ? Money.tryParse(amount.text) : null;
    final tax = dividend
        ? Money.tryParse(fee.text.trim().isEmpty ? '0' : fee.text)
        : null;
    return PopScope(
      canPop: !saving,
      child: AppScaffold(
        body: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: holding == null ? '新增持仓' : venue.operationLabel(kind),
                leading: AppHeaderTextButton(
                  label: '取消',
                  onPressed: saving ? null : () => Navigator.pop(context),
                ),
                actions: [
                  AppHeaderTextButton(
                    label: '保存',
                    loading: saving,
                    onPressed: saving ? null : _save,
                  ),
                ],
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space16,
                      AppSpacing.space8,
                      AppSpacing.space16,
                      AppSpacing.space24,
                    ),
                    children: [
                      if (holding == null) ...[
                        AppFormSection(
                          title: '投资产品',
                          trailing: widget.data.products.isNotEmpty
                              ? AppPopupMenuButton(
                                  icon: RemixIcons.search_line,
                                  tooltip: '选择已有产品',
                                  items: [
                                    for (final p in widget.data.products.values)
                                      AppPopupMenuAction(
                                        label: '${p.name} ${p.code}'
                                            .trimRight(),
                                        onPressed: () => _selectProduct(p),
                                      ),
                                  ],
                                )
                              : null,
                          children: [
                            AppPlainChoiceChipFormRow<InvestmentVenue>(
                              label: '产品类别',
                              value: venue,
                              options: [
                                for (final v in InvestmentVenue.values)
                                  AppChoiceChipOption(value: v, label: v.label),
                              ],
                              onChanged: (v) {
                                setState(() => venue = v);
                                if (!_nameEdited) name.clear();
                                _scheduleLookup();
                              },
                            ),
                            AppPlainTextFormRow(
                              label: '产品代码',
                              controller: code,
                              requiredIndicator: true,
                              validator: (s) => s == null || s.trim().isEmpty
                                  ? '请填写产品代码'
                                  : null,
                              onChanged: (_) {
                                if (!_nameEdited) name.clear();
                                _scheduleLookup();
                              },
                            ),
                            AppPlainTextFormRow(
                              label: '产品名称',
                              controller: name,
                              requiredIndicator: true,
                              validator: (s) => s == null || s.trim().isEmpty
                                  ? '请填写产品名称'
                                  : null,
                              onChanged: (v) {
                                _nameEdited = v.isNotEmpty;
                                _revision++;
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.space16),
                      ],
                      AppFormSection(
                        title: product?.name ?? InvestmentKind.opening.label,
                        description: [
                          widget.data.name,
                          if (product != null)
                            '${venue.label} ${product.code}'.trimRight(),
                          if (venue == InvestmentVenue.usa ||
                              venue == InvestmentVenue.hongKong)
                            '金额按人民币折算填写',
                        ].join(' · '),
                        children: [
                          AppPlainSelectFormRow<DateTime>(
                            label: standaloneFee ? '扣款时间' : '发生时间',
                            value: time,
                            valueText: formatDateTimeLabel(time),
                            placeholder: '选择时间',
                            onTap: (_) => _pickTime(),
                          ),
                          if (kind.usesTradeTerms) ...[
                            _termsField(
                              qty,
                              venue.quantityLabel,
                              supporting: opening ? '尚未持有可填 0，成本留空' : null,
                              calculated: preview == null
                                  ? null
                                  : formatQuantity(preview.quantity),
                            ),
                            _termsField(
                              amount,
                              opening ? '持仓总成本' : '成交总额',
                              calculated: preview?.total.format(),
                              supporting: opening ? null : '不含费用',
                            ),
                            _termsField(
                              unitPrice,
                              opening ? '成本单价' : '成交单价',
                              calculated: preview?.unitPrice?.toString(),
                            ),
                          ] else if (kind == InvestmentKind.bonus)
                            _numberField(qty, '到账股数', hint: '股')
                          else if (!standaloneFee)
                            _numberField(
                              amount,
                              dividend ? '税前分红' : '收入金额',
                              hint: '人民币元',
                              onChanged: dividend
                                  ? (_) => setState(() {})
                                  : null,
                            ),
                          if (!opening && kind != InvestmentKind.bonus)
                            _numberField(
                              fee,
                              standaloneFee
                                  ? '扣款金额'
                                  : dividend
                                  ? '税费'
                                  : '费用合计',
                              hint: '人民币元',
                              onChanged: dividend
                                  ? (_) => setState(() {})
                                  : null,
                              supporting: gross != null && tax != null
                                  ? '净到账额 ¥${(gross - tax).format()}'
                                  : null,
                            ),
                          if (standaloneFee)
                            AppPlainTextFormRow(
                              label: '备注',
                              controller: note,
                              hintText: '选填，如托管费',
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (error case final message?)
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.space12),
                  child: AppStatusBanner(
                    message: message,
                    tone: AppStatusBannerTone.danger,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _numberField(
    TextEditingController controller,
    String label, {
    String? hint,
    String? supporting,
    ValueChanged<String>? onChanged,
  }) => AppPlainTextFormRow(
    label: label,
    controller: controller,
    hintText: hint,
    supportingText: supporting,
    onChanged: onChanged,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
  );

  Widget _termsField(
    TextEditingController controller,
    String label, {
    String? calculated,
    String? supporting,
  }) => _numberField(
    controller,
    label,
    hint: calculated == null ? '三项选填两项' : '计算值 $calculated',
    supporting: supporting,
    onChanged: (_) => setState(() => error = null),
  );

  void _selectProduct(InvestmentProduct product) {
    _revision++;
    _debounce?.cancel();
    _nameEdited = false;
    setState(() {
      name.text = product.name;
      code.text = product.code;
      venue = switch (product.market) {
        'hk' => InvestmentVenue.hongKong,
        'us' => InvestmentVenue.usa,
        'fund' =>
          venue == InvestmentVenue.exchange ? venue : InvestmentVenue.fund,
        _ => InvestmentVenue.mainland,
      };
    });
  }

  Future<void> _pickTime() async {
    final day = await showDatePicker(
      context: context,
      initialDate: time,
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (day == null || !mounted) return;
    final clock = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(time),
    );
    if (clock != null && mounted) {
      setState(
        () => time = DateTime(
          day.year,
          day.month,
          day.day,
          clock.hour,
          clock.minute,
        ),
      );
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final actions = ref.read(investmentActionsProvider);
      final holding = widget.holding;
      final product = holding == null
          ? actions.resolveProduct(
              widget.data,
              venue: venue,
              name: name.text,
              code: code.text,
            )
          : widget.data.products[holding.product]!;
      await actions.save(
        widget.account,
        product,
        venue: venue,
        kind: kind,
        quantity: qty.text,
        amount: amount.text,
        unitPrice: unitPrice.text,
        fee: fee.text,
        note: note.text,
        time: time,
        previous: widget.previous,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = e is FormatException ? e.message : '保存失败，请稍后重试';
        });
      }
    }
  }
}
