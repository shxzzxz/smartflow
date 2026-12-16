import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../application/investment/investment_query_api.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/error/app_exception.dart';
import '../../../core/time/date_label.dart';
import '../presentation/investment_trade_input.dart';
import '../presentation/investment_form_validation.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/app_datetime_picker.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/feature/shared/widget/account/account_picker_sheet.dart';
import 'package:smartflow/feature/shared/widget/finance/money_input.dart';
import 'package:smartflow/feature/shared/widget/form/plain_transaction_fields.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/investment_labels.dart';
import '../view_model/investment_form_view_model.dart';
import 'investment_page.dart';

class InvestmentFormPage extends ConsumerWidget {
  const InvestmentFormPage({required this.target, super.key});
  final InvestmentFormTarget target;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(investmentFormViewModelProvider(target));
    if (!state.loading && state.snapshot != null) {
      return _InvestmentFormContent(
        key: ValueKey(target),
        target: target,
        initialValues: state.initialValues,
      );
    }
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppPageHeader(title: '投资表单'),
            Expanded(
              child: Center(
                child: state.loading
                    ? const CircularProgressIndicator()
                    : AppStatusBanner(
                        message: state.error ?? '投资表单加载失败。',
                        tone: AppStatusTone.danger,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InvestmentFormContent extends ConsumerStatefulWidget {
  const _InvestmentFormContent({
    required this.target,
    required this.initialValues,
    super.key,
  });
  final InvestmentFormTarget target;
  final InvestmentFormInitialValues initialValues;

  @override
  ConsumerState<_InvestmentFormContent> createState() =>
      _InvestmentFormContentState();
}

class _InvestmentFormContentState
    extends ConsumerState<_InvestmentFormContent> {
  final _formKey = GlobalKey<FormState>();
  bool _validationAttempted = false;
  final _name = TextEditingController();
  final _code = TextEditingController();
  final _quantity = TextEditingController();
  final _total = TextEditingController();
  final _price = TextEditingController();
  final _fee = TextEditingController();
  final _note = TextEditingController();
  final _external = TextEditingController();
  final _platform = TextEditingController();
  final _cash = {for (final c in Currency.values) c: TextEditingController()};
  final _rates = {for (final c in Currency.values) c: TextEditingController()};
  bool _typedName = false;
  InvestmentFormState get _state =>
      ref.read(investmentFormViewModelProvider(widget.target));
  InvestmentFormViewModel get _notifier =>
      ref.read(investmentFormViewModelProvider(widget.target).notifier);
  InvestmentProductKind get _kind => _state.productKind;
  HoldingVenue get _venue => _state.venue;
  Currency get _currency => _state.currency;
  DateTime get _date => _state.occurredAt!;
  String? get _selectedProduct => _state.selectedProductId;
  String? get _selectedPlatform => _state.platformId;
  String? get _settlementAccount => _state.settlementAccountId;

  late final _subscription = ref.listenManual(
    investmentFormViewModelProvider(widget.target),
    (previous, next) {
      if (previous?.selectedProductId != next.selectedProductId) {
        final p = next.selectedProduct;
        if (p != null) {
          _name.text = p.name;
          _code.text = p.code;
          _typedName = true;
        }
      }
      if (!_typedName && next.nameSuggestion != null) {
        _name.text = next.nameSuggestion!;
      }
      for (final e in next.rateSuggestions.entries) {
        if (_rates[e.key]!.text.isEmpty) _rates[e.key]!.text = e.value;
      }
    },
  );

  @override
  void initState() {
    super.initState();
    final values = widget.initialValues;
    _name.text = values.name;
    _code.text = values.code;
    _quantity.text = values.quantity;
    _total.text = values.total;
    _fee.text = values.fee;
    _note.text = values.note;
    _external.text = values.externalPrincipal;
    _platform.text = values.platformPrincipal;
    _typedName = values.name.isNotEmpty;
    for (final entry in {...values.rates, ..._state.rateSuggestions}.entries) {
      _rates[entry.key]!.text = entry.value;
    }
    _subscription;
  }

  @override
  void dispose() {
    _subscription.close();
    for (final c in [
      _name,
      _code,
      _quantity,
      _total,
      _price,
      _fee,
      _note,
      _external,
      _platform,
      ..._cash.values,
      ..._rates.values,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _lookup() {
    _notifier.lookupName(_code.text);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(investmentFormViewModelProvider(widget.target));
    final mode = widget.target.mode;
    final activityKind =
        state.activity?.kind ??
        widget.target.kind ??
        InvestmentActivityKind.opening;
    final platformMode =
        mode == InvestmentFormMode.platform ||
        mode == InvestmentFormMode.account;
    final productMode =
        mode == InvestmentFormMode.holding ||
        mode == InvestmentFormMode.product;
    final trade = [
      InvestmentActivityKind.opening,
      InvestmentActivityKind.buy,
      InvestmentActivityKind.sell,
      InvestmentActivityKind.rights,
    ].contains(activityKind);
    final quantityOnly = activityKind == InvestmentActivityKind.bonus;
    final title = switch (mode) {
      InvestmentFormMode.platform =>
        widget.target.platformId == null ? '新建交易平台' : '编辑交易平台',
      InvestmentFormMode.account => '添加币种账户',
      InvestmentFormMode.holding => '新增持仓',
      InvestmentFormMode.product => '更正产品资料',
      InvestmentFormMode.activity =>
        '${state.activity == null ? '' : '更正'}${investmentActivityLabel(activityKind, _venue)}',
    };
    final base = state.baseCurrency;
    final externalAccount = state.settlementAccount;
    final currencies = state.rateCurrencies;
    final settlementAccounts = state.settlementAccounts;
    final enabled = !state.submitting && !state.readOnly;
    return AppScaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _validationAttempted
              ? AutovalidateMode.onUserInteraction
              : AutovalidateMode.disabled,
          child: Column(
            children: [
              AppPageHeader(
                title: title,
                actions: [
                  AppHeaderTextButton(
                    label: '保存',
                    loading: state.submitting,
                    onPressed:
                        enabled && !state.loading && state.snapshot != null
                        ? _submit
                        : null,
                  ),
                ],
              ),
              Expanded(
                child: state.loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.space20,
                          AppSpacing.space16,
                          AppSpacing.space20,
                          AppSpacing.space24,
                        ),
                        children: [
                          if (state.readOnly) ...[
                            const AppStatusBanner(
                              message: '归档持仓只读，请先恢复后再更正。',
                              tone: AppStatusTone.warning,
                            ),
                            const SizedBox(height: AppSpacing.space16),
                          ],
                          if (state.error case final error?) ...[
                            AppStatusBanner(
                              message: error,
                              tone: AppStatusTone.danger,
                            ),
                            const SizedBox(height: AppSpacing.space16),
                          ],
                          IgnorePointer(
                            ignoring: !enabled,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (mode == InvestmentFormMode.holding) ...[
                                  AppFormSection(
                                    title: '交易平台',
                                    children: [
                                      AppPlainSelectMenuFormRow<String>(
                                        label: '交易平台',
                                        requiredIndicator: true,
                                        validator: (value) =>
                                            value == null || value.isEmpty
                                            ? '请选择可用的交易平台。'
                                            : null,
                                        value: _selectedPlatform ?? '',
                                        options: [
                                          const AppSelectOption(
                                            value: '',
                                            label: '请选择交易平台',
                                          ),
                                          for (final platform
                                              in state.snapshot?.platforms
                                                      .where(
                                                        (p) => !p.archived,
                                                      ) ??
                                                  <InvestmentPlatformSummary>[])
                                            AppSelectOption(
                                              value: platform.id,
                                              label: platform.name,
                                            ),
                                        ],
                                        onChanged: (value) =>
                                            _notifier.selectPlatform(
                                              value.isEmpty ? null : value,
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.space24),
                                ],
                                if (mode == InvestmentFormMode.platform) ...[
                                  AppFormSection(
                                    title: '基本信息',
                                    children: [
                                      _field(
                                        _name,
                                        '平台名称',
                                        numeric: false,
                                        requiredIndicator: true,
                                        validator: (value) =>
                                            validateInvestmentName(
                                              value,
                                              '平台名称',
                                            ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.space24),
                                ],
                                if (productMode) ...[
                                  AppFormSection(
                                    title: '产品信息',
                                    children: [
                                      if (mode == InvestmentFormMode.holding)
                                        AppPlainSelectMenuFormRow<String>(
                                          label: '产品',
                                          value: _selectedProduct ?? '',
                                          options: [
                                            const AppSelectOption(
                                              value: '',
                                              label: '手动新增产品',
                                            ),
                                            for (final p
                                                in state.snapshot?.products ??
                                                    <InvestmentProduct>[])
                                              AppSelectOption(
                                                value: p.id,
                                                label: '${p.name} · ${p.code}',
                                              ),
                                          ],
                                          onChanged: (value) {
                                            _notifier.selectProduct(
                                              value.isEmpty ? null : value,
                                            );
                                          },
                                        ),
                                      if (_selectedProduct == null) ...[
                                        AppPlainSelectMenuFormRow<String>(
                                          label: '交易所',
                                          value: state.exchange?.code ?? '',
                                          options: [
                                            const AppSelectOption(
                                              value: '',
                                              label: '未填写',
                                            ),
                                            for (final exchange
                                                in SecurityExchange.values)
                                              AppSelectOption(
                                                value: exchange.code,
                                                label: exchange.label,
                                              ),
                                          ],
                                          onChanged: (value) {
                                            _notifier.changeExchange(
                                              value.isEmpty
                                                  ? null
                                                  : SecurityExchange.parse(
                                                      value,
                                                    ),
                                            );
                                            _lookup();
                                          },
                                        ),
                                        AppPlainSelectMenuFormRow<
                                          InvestmentProductKind
                                        >(
                                          label: '类别',
                                          value: _kind,
                                          options: [
                                            for (final k
                                                in InvestmentProductKind.values)
                                              AppSelectOption(
                                                value: k,
                                                label:
                                                    k ==
                                                        InvestmentProductKind
                                                            .stock
                                                    ? '股票'
                                                    : '基金',
                                              ),
                                          ],
                                          onChanged:
                                              mode == InvestmentFormMode.product
                                              ? null
                                              : (value) {
                                                  _notifier.changeProductKind(
                                                    value,
                                                  );
                                                  _lookup();
                                                },
                                        ),
                                        _field(
                                          _code,
                                          '产品代码',
                                          numeric: false,
                                          requiredIndicator: true,
                                          validator: validateInvestmentCode,
                                          onChanged: (_) => _lookup(),
                                        ),
                                        _field(
                                          _name,
                                          '产品名称',
                                          numeric: false,
                                          hintText: '可查询或手填',
                                          requiredIndicator: true,
                                          validator: (value) =>
                                              validateInvestmentName(
                                                value,
                                                '产品名称',
                                              ),
                                          supportingText: state.nameLookupFailed
                                              ? '网络获取失败'
                                              : state.exchange == null &&
                                                    !(_kind ==
                                                            InvestmentProductKind
                                                                .fund &&
                                                        _venue ==
                                                            HoldingVenue
                                                                .offExchange)
                                              ? '填写交易所后可自动查询资料和报价'
                                              : null,
                                          onChanged: (_) {
                                            _typedName = true;
                                            ref
                                                .read(
                                                  investmentFormViewModelProvider(
                                                    widget.target,
                                                  ).notifier,
                                                )
                                                .cancelNameLookup();
                                          },
                                        ),
                                      ],
                                      if (_kind == InvestmentProductKind.fund &&
                                          mode == InvestmentFormMode.holding)
                                        AppPlainSelectMenuFormRow<HoldingVenue>(
                                          label: '持有方式',
                                          value: _venue,
                                          options: [
                                            for (final v in HoldingVenue.values)
                                              AppSelectOption(
                                                value: v,
                                                label:
                                                    v == HoldingVenue.exchange
                                                    ? '场内'
                                                    : '场外',
                                              ),
                                          ],
                                          onChanged: (v) {
                                            _notifier.changeVenue(v);
                                            _lookup();
                                          },
                                        ),
                                      if (mode == InvestmentFormMode.holding)
                                        _currencyField(),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.space24),
                                ],
                                if (!platformMode &&
                                    mode != InvestmentFormMode.product) ...[
                                  AppFormSection(
                                    title: mode == InvestmentFormMode.holding
                                        ? '期初持仓'
                                        : '活动信息',
                                    description: state.product == null
                                        ? null
                                        : '${state.product!.name} · ${state.product!.code} · ${_currency.code}',
                                    children: [
                                      AppPlainValueRow(
                                        label: '发生时间',
                                        value: formatDateTimeLabel(_date),
                                        maxLines: 2,
                                        valueAlignment:
                                            AppPlainRowValueAlignment.start,
                                        onTap: () async {
                                          final date =
                                              await showAppDateTimePicker(
                                                context: context,
                                                initialDateTime: _date,
                                              );
                                          if (date != null && mounted) {
                                            _notifier.changeOccurredAt(date);
                                          }
                                        },
                                      ),
                                      if (trade || quantityOnly)
                                        _field(
                                          _quantity,
                                          '数量',
                                          hintText:
                                              _kind ==
                                                  InvestmentProductKind.stock
                                              ? '股'
                                              : '份',
                                          validator: (_) =>
                                              _validateTrade(activityKind),
                                        ),
                                      if (!quantityOnly)
                                        _money(
                                          _total,
                                          activityKind ==
                                                  InvestmentActivityKind
                                                      .dividend
                                              ? '税前分红'
                                              : activityKind ==
                                                    InvestmentActivityKind.fee
                                              ? '扣款金额'
                                              : activityKind ==
                                                    InvestmentActivityKind
                                                        .opening
                                              ? '期初总成本'
                                              : '成交总额',
                                          validator: trade
                                              ? (_) =>
                                                    _validateTrade(activityKind)
                                              : (value) =>
                                                    validateInvestmentMoney(
                                                      value,
                                                      _currency,
                                                      required: true,
                                                    ),
                                        ),
                                      if (trade) ...[
                                        _field(
                                          _price,
                                          '单价',
                                          hintText: _currency.code,
                                          validator: (_) =>
                                              _validateTrade(activityKind),
                                        ),
                                        AppStatusBanner(
                                          message: _tradePreview(activityKind),
                                          tone: AppStatusTone.info,
                                        ),
                                      ],
                                      if ([
                                        InvestmentActivityKind.buy,
                                        InvestmentActivityKind.sell,
                                        InvestmentActivityKind.rights,
                                        InvestmentActivityKind.dividend,
                                      ].contains(activityKind))
                                        _money(
                                          _fee,
                                          activityKind ==
                                                  InvestmentActivityKind
                                                      .dividend
                                              ? '代扣税费'
                                              : '费用',
                                        ),
                                      if (activityKind ==
                                          InvestmentActivityKind.dividend)
                                        AppPlainValueRow(
                                          label: '净到账预览',
                                          value:
                                              '${_netDividend()} ${_currency.code}',
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.space24),
                                  if (activityKind ==
                                          InvestmentActivityKind.buy ||
                                      activityKind ==
                                          InvestmentActivityKind.sell) ...[
                                    AppFormSection(
                                      title: '资金结算',
                                      children: [
                                        AppPlainSelectFormRow<String>(
                                          label: '结算账户',
                                          value: _settlementAccount,
                                          valueText: externalAccount == null
                                              ? null
                                              : '${externalAccount.name} · ${externalAccount.balance.currency.code}',
                                          placeholder:
                                              '平台 ${_currency.code} 投资账户',
                                          onTap: (_) async {
                                            final selection =
                                                await showOptionalAccountPickerSheet(
                                                  context: context,
                                                  accounts: settlementAccounts,
                                                  selectedId:
                                                      _settlementAccount,
                                                  noneLabel:
                                                      '平台 ${_currency.code} 投资账户',
                                                );
                                            if (selection == null || !mounted) {
                                              return;
                                            }
                                            setState(() {
                                              _external.clear();
                                              _platform.clear();
                                            });
                                            _notifier.selectSettlementAccount(
                                              selection.accountId,
                                            );
                                          },
                                        ),
                                        if (externalAccount != null) ...[
                                          _money(
                                            _external,
                                            '外部实际本金',
                                            currency: externalAccount
                                                .balance
                                                .currency,
                                            validator: (value) =>
                                                validateInvestmentMoney(
                                                  value,
                                                  externalAccount
                                                      .balance
                                                      .currency,
                                                  required:
                                                      externalAccount
                                                          .balance
                                                          .currency !=
                                                      _currency,
                                                ),
                                          ),
                                          _money(
                                            _platform,
                                            '平台实际本金',
                                            supportingText: '留空时按成交额和费用预填',
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: AppSpacing.space24),
                                  ],
                                  if (mode != InvestmentFormMode.holding)
                                    AppFormSection(
                                      children: [
                                        NotePlainFormRow(controller: _note),
                                      ],
                                    ),
                                  const SizedBox(height: AppSpacing.space24),
                                ],
                                if (mode == InvestmentFormMode.account ||
                                    (mode == InvestmentFormMode.platform &&
                                        widget.target.platformId == null)) ...[
                                  AppFormSection(
                                    title: mode == InvestmentFormMode.platform
                                        ? '可用资金'
                                        : '期初现金',
                                    description:
                                        mode == InvestmentFormMode.account
                                        ? '按对账单填写，可留空。'
                                        : null,
                                    children: [
                                      if (mode == InvestmentFormMode.account)
                                        _currencyField(),
                                      for (final c
                                          in mode == InvestmentFormMode.platform
                                              ? [
                                                  Currency.cny,
                                                  Currency.hkd,
                                                  Currency.usd,
                                                ]
                                              : [_currency])
                                        _money(_cash[c]!, c.code, currency: c),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.space24),
                                ],
                                if (mode != InvestmentFormMode.product &&
                                    (mode != InvestmentFormMode.platform ||
                                        widget.target.platformId == null) &&
                                    currencies.isNotEmpty)
                                  AppFormSection(
                                    title: '入账汇率',
                                    children: [
                                      for (final c in currencies)
                                        _field(
                                          _rates[c]!,
                                          c.code,
                                          numeric: false,
                                          hintText:
                                              '1 ${c.code} = ? ${base.code}',
                                          validator: (value) =>
                                              validateInvestmentRate(
                                                value,
                                                required: _requiresRate(c),
                                              ),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _currencyField() => AppPlainSelectMenuFormRow<Currency>(
    label: '交易币种',
    value: _currency,
    options: [
      for (final c in Currency.values)
        AppSelectOption(value: c, label: '${c.code} · ${c.label}'),
    ],
    onChanged: _selectedProduct != null
        ? null
        : (c) {
            _notifier.changeCurrency(c);
            _lookup();
          },
  );

  Widget _money(
    TextEditingController controller,
    String label, {
    Currency? currency,
    String? supportingText,
    FormFieldValidator<String>? validator,
  }) => MoneyPlainFormRow(
    controller: controller,
    label: label,
    currency: currency ?? _currency,
    hintText: (currency ?? _currency).code,
    supportingText: supportingText,
    validator:
        validator ??
        (value) => validateInvestmentMoney(value, currency ?? _currency),
    onChanged: (_) => setState(() {}),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool numeric = true,
    String? hintText,
    String? supportingText,
    ValueChanged<String>? onChanged,
    bool requiredIndicator = false,
    FormFieldValidator<String>? validator,
  }) => AppPlainTextFormRow(
    controller: controller,
    label: label,
    hintText: hintText,
    supportingText: supportingText,
    requiredIndicator: requiredIndicator,
    validator: validator,
    keyboardType: numeric
        ? const TextInputType.numberWithOptions(decimal: true)
        : TextInputType.text,
    onChanged: (value) {
      onChanged?.call(value);
      setState(() {});
    },
  );

  Future<void> _submit() async {
    final mode = widget.target.mode;
    final state = ref.read(investmentFormViewModelProvider(widget.target));
    if (state.loading ||
        state.submitting ||
        state.readOnly ||
        state.snapshot == null) {
      return;
    }
    setState(() => _validationAttempted = true);
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (mode == InvestmentFormMode.product &&
        !await confirmInvestmentAction(
          context,
          '更正共用产品',
          '所有关联该产品的交易平台都会显示更新后的名称和代码。',
        )) {
      return;
    }
    if (!mounted) return;
    if (state.activity != null &&
        !await confirmInvestmentAction(
          context,
          '更正投资活动',
          '将重算持仓成本、后续卖出盈亏和关联账务。若发生超卖，本次更正将回滚。',
        )) {
      return;
    }
    if (!mounted) return;
    final outcome = await ref
        .read(investmentFormViewModelProvider(widget.target).notifier)
        .submit(
          InvestmentFormInput(
            name: _name.text,
            code: _code.text,
            quantity: _quantity.text,
            total: _total.text,
            price: _price.text,
            fee: _fee.text,
            note: _note.text,
            rates: {for (final e in _rates.entries) e.key: e.value.text},
            cash: {for (final e in _cash.entries) e.key: e.value.text},
            externalPrincipal: _external.text,
            platformPrincipal: _platform.text,
          ),
        );
    if (!mounted) return;
    if (outcome is UiActionSuccess<String>) {
      Navigator.of(context).pop();
    }
  }

  String? _validateTrade(InvestmentActivityKind kind) {
    try {
      resolveInvestmentTrade(
        quantity: _quantity.text,
        total: kind == InvestmentActivityKind.bonus ? '0' : _total.text,
        price: kind == InvestmentActivityKind.bonus ? '' : _price.text,
        currency: _currency,
        opening:
            kind == InvestmentActivityKind.opening ||
            kind == InvestmentActivityKind.bonus,
      );
      return null;
    } on AppException catch (error) {
      return error.message;
    }
  }

  bool _requiresRate(Currency currency) {
    if (widget.target.mode == InvestmentFormMode.platform ||
        widget.target.mode == InvestmentFormMode.account) {
      final cash = Money.tryParse(_cash[currency]?.text, currency: currency);
      return cash != null && cash.minorUnits != 0;
    }
    final external = _state.settlementAccount;
    final base = _state.baseCurrency;
    return external == null ||
        (_currency != base && external.balance.currency != base);
  }

  String _tradePreview(InvestmentActivityKind kind) {
    try {
      final resolved = resolveInvestmentTrade(
        quantity: _quantity.text,
        total: _total.text,
        price: _price.text,
        currency: _currency,
        opening: kind == InvestmentActivityKind.opening,
      );
      final unit = resolved.quantity == 0
          ? '—'
          : (resolved.amount.major.toDouble() * 1000000 / resolved.quantity)
                .toStringAsFixed(6);
      return '成交核对：${investmentQuantity(resolved.quantity)} · ${resolved.amount.format()} ${_currency.code} · 单价 $unit';
    } on AppException {
      return '填写任意两项后显示成交核对，保存时检查一致性。';
    }
  }

  String _netDividend() {
    final total = Money.tryParse(_total.text, currency: _currency);
    final fee = Money.tryParse(
      _fee.text.isEmpty ? '0' : _fee.text,
      currency: _currency,
    );
    return total == null || fee == null ? '—' : (total - fee).format();
  }
}
