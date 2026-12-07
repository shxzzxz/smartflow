import 'package:flutter/material.dart';
import 'package:rational/rational.dart';
import '../../../core/money/currency.dart';
import '../../../core/money/money.dart';
import '../../../core/money/booking_rates.dart';
import '../../../application/shared/financial_data/cross_rate.dart';
import '../../shared/provider/booking_quote_provider.dart';
import '../../../widget/business/finance/booking_rate_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/radius.dart';
import '../../../design_system/token/spacing.dart';
import '../../../design_system/widget/app_datetime_picker.dart';
import '../../../design_system/widget/app_form_field.dart';
import '../../../design_system/widget/app_form_section.dart';
import '../../../design_system/widget/app_page_header.dart';
import '../../../design_system/widget/app_plain_form_field.dart';
import '../../../design_system/widget/app_plain_form_row.dart';
import '../../../application/analytics/analytics_query_api.dart';
import '../../../shared/account_profile/account_profile_kind.dart';
import '../view_model/asset_views_provider.dart';
import 'package:smartflow/widget/business/finance/money_input.dart';
import 'package:smartflow/widget/business/form/plain_transaction_fields.dart';
import 'package:smartflow/widget/business/icon/business_icon.dart';
import 'package:smartflow/widget/business/icon/icon_catalog_picker.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../presentation/account_creation_presets.dart';
import '../view_model/account_form_view_model.dart';
import '../../../design_system/widget/app_scaffold.dart';

class AccountFormPage extends ConsumerStatefulWidget {
  const AccountFormPage({
    this.accountId,
    this.viewId,
    this.creationPreset,
    super.key,
  });

  final String? accountId;
  final AccountCreationPreset? creationPreset;
  final String? viewId;

  @override
  ConsumerState<AccountFormPage> createState() => _AccountFormPageState();
}

class _AccountFormPageState extends ConsumerState<AccountFormPage> {
  @override
  void initState() {
    super.initState();
    final preset = widget.creationPreset;
    if (widget.accountId == null && preset != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(
              accountFormViewModelProvider(
                null,
                viewId: widget.viewId,
              ).notifier,
            )
            .initializeNewAccount(kind: preset.kind, iconKey: preset.iconKey);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accountId = widget.accountId;
    final asyncState = ref.watch(
      accountFormViewModelProvider(accountId, viewId: widget.viewId),
    );
    return switch (asyncState) {
      AsyncData(value: final formState) when formState != null =>
        _AccountFormContent(
          key: ValueKey<String>(
            '${accountId ?? 'new'}:${widget.creationPreset?.id ?? ''}',
          ),
          accountId: accountId,
          initialState: formState,
          viewId: widget.viewId,
          creationPreset: widget.creationPreset,
        ),
      AsyncData(value: null) => const _AccountFormStatusPage(
        title: '编辑账户',
        child: Text('账户不存在'),
      ),
      AsyncError() => _AccountFormStatusPage(
        title: accountId == null ? '新建账户' : '编辑账户',
        child: const Text('账户加载失败，请稍后重试'),
      ),
      _ => _AccountFormStatusPage(
        title: accountId == null ? '新建账户' : '编辑账户',
        child: const CircularProgressIndicator(),
      ),
    };
  }
}

class _AccountFormStatusPage extends StatelessWidget {
  const _AccountFormStatusPage({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(title: title),
            Expanded(child: Center(child: child)),
          ],
        ),
      ),
    );
  }
}

class _AccountFormContent extends ConsumerStatefulWidget {
  const _AccountFormContent({
    required this.accountId,
    required this.initialState,
    required this.creationPreset,
    this.viewId,
    super.key,
  });

  final String? accountId;
  final AccountFormState initialState;
  final String? viewId;
  final AccountCreationPreset? creationPreset;

  @override
  ConsumerState<_AccountFormContent> createState() =>
      _AccountFormContentState();
}

class _AccountFormContentState extends ConsumerState<_AccountFormContent> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _openingBalanceController;
  late final TextEditingController _creditLimitController;
  late final TextEditingController _noteController;
  late final FocusNode _nameFocusNode;

  bool get _isEditMode => widget.accountId != null;
  late Currency _currency;
  Rational? _pinned;

  @override
  void initState() {
    super.initState();
    final initialValues = widget.initialState.initialValues;
    _currency = initialValues.currency;
    _nameController = TextEditingController(
      text: _isEditMode
          ? initialValues.name
          : widget.creationPreset?.defaultName ?? initialValues.name,
    );
    _openingBalanceController = TextEditingController(
      text: initialValues.openingBalance,
    );
    _creditLimitController = TextEditingController(
      text: initialValues.creditLimit,
    );
    _noteController = TextEditingController(text: initialValues.note);
    _nameFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _nameFocusNode.dispose();
    _nameController.dispose();
    _openingBalanceController.dispose();
    _creditLimitController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _buildFormScaffold(context, widget.initialState);
  }

  Widget _buildFormScaffold(BuildContext context, AccountFormState formState) {
    final colors = Theme.of(context).colorScheme;
    final reference = _currency == ledgerBaseCurrency
        ? null
        : referenceRate(
            original: _currency,
            base: ledgerBaseCurrency,
            asOf: DateTime.now(),
            quotes: ref.watch(bookingQuotesProvider).value?.quotes ?? {},
          );
    final notifier = ref.read(
      accountFormViewModelProvider(
        widget.accountId,
        viewId: widget.viewId,
      ).notifier,
    );
    final groupsAsync = ref.watch(assetViewGroupsProvider(formState.viewId));
    final groups = groupsAsync.value ?? const <AssetViewGroup>[];
    final selectedGroup = groups
        .where((group) => group.id == formState.groupId)
        .firstOrNull;
    final selectedGroupName =
        selectedGroup?.name ?? (groupsAsync.isLoading ? '分组加载中' : '未分组');

    return AppScaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _AccountFormHeader(
                title: _isEditMode ? '编辑账户' : '新建账户',
                submitting: formState.submitting,
                onSave: _submit,
              ),
              if (!_isEditMode) ...[
                _AccountKindTabs(kind: formState.kind, onChanged: _setKind),
              ],
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space20,
                    AppSpacing.space16,
                    AppSpacing.space20,
                    AppSpacing.space24,
                  ),
                  children: [
                    AppFormSection(
                      title: '账户图标',
                      children: [
                        IconCatalogPicker(
                          usage: BusinessIconUsage.account,
                          selectedRef: formState.iconKey,
                          onChanged: notifier.setIconKey,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.space24),
                    AppFormSection(
                      title: '基本信息',
                      children: [
                        AppPlainTextFormRow(
                          label: '账户名称',
                          requiredIndicator: true,
                          controller: _nameController,
                          focusNode: _nameFocusNode,
                          hintText: '请输入账户名称',
                          textInputAction: TextInputAction.next,
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? '请输入账户名称'
                              : null,
                        ),
                        AppPlainSelectFormRow<Currency>(
                          label: '账户币种',
                          placeholder: '选择币种',
                          showChevron: !_isEditMode,
                          value: _currency,
                          valueText: '${_currency.label} (${_currency.code})',
                          onTap: _isEditMode
                              ? null
                              : (select) async {
                                  final c =
                                      await showModalBottomSheet<Currency>(
                                        context: context,
                                        showDragHandle: true,
                                        builder: (ctx) => SafeArea(
                                          child: ListView(
                                            shrinkWrap: true,
                                            children: [
                                              for (final c in Currency.values)
                                                ListTile(
                                                  title: Text(
                                                    '${c.label} (${c.code})',
                                                  ),
                                                  onTap: () =>
                                                      Navigator.pop(ctx, c),
                                                ),
                                            ],
                                          ),
                                        ),
                                      );
                                  if (mounted && c != null) select(c);
                                },
                          onChanged: (c) {
                            if (c != null && !_isEditMode && c != _currency) {
                              setState(() {
                                _currency = c;
                                _pinned = null;
                                _openingBalanceController.text = '0';
                                _creditLimitController.clear();
                              });
                            }
                          },
                        ),
                        if (showsManualBalanceField(formState.kind))
                          MoneyPlainFormRow(
                            currency: _currency,
                            label: manualBalanceLabel(
                              kind: formState.kind,
                              isEdit: _isEditMode,
                            ),
                            controller: _openingBalanceController,
                            hintText: manualBalanceHint(
                              kind: formState.kind,
                              isEdit: _isEditMode,
                            ),
                            validator: (text) => validateNonNegativeMoneyText(
                              text,
                              currency: _currency,
                            ),
                          ),
                        if (_currency != ledgerBaseCurrency &&
                            showsManualBalanceField(formState.kind))
                          ValueListenableBuilder(
                            valueListenable: _openingBalanceController,
                            builder: (context, v, _) {
                              final before = _isEditMode
                                  ? Money.parse(
                                      formState.initialValues.openingBalance,
                                      currency: _currency,
                                    )
                                  : Money.zero(_currency);
                              final delta =
                                  (Money.tryParse(
                                        v.text,
                                        currency: _currency,
                                      ) ??
                                      before) -
                                  before;
                              if (delta.minorUnits == 0) {
                                return const SizedBox.shrink();
                              }
                              return BookingRateField(
                                original: delta,
                                base: ledgerBaseCurrency,
                                quote: reference,
                                pinned: _pinned,
                                onChanged: (r) => setState(() => _pinned = r),
                              );
                            },
                          ),
                        if (!_isEditMode || formState.isInView)
                          AppPlainSelectFormRow<String>(
                            label: '账户分组',
                            value: formState.groupId,
                            valueText: formState.groupId == null
                                ? null
                                : selectedGroupName,
                            placeholder: '未分组',
                            supportingText: _isEditMode
                                ? '仅修改当前视图内的分组'
                                : '账户将加入当前视图',
                            onTap: (onSelected) =>
                                _showGroupSheet(groups, onSelected),
                            onChanged: notifier.setGroupId,
                          ),
                        AppPlainTextFormRow(
                          label: '备注',
                          controller: _noteController,
                          hintText: '请输入备注（可选）',
                        ),
                      ],
                    ),
                    if (isCreditManagedAccountKind(formState.kind)) ...[
                      const SizedBox(height: AppSpacing.space24),
                      AppFormSection(
                        title: formState.kind == AccountProfileKind.credit
                            ? '信用设置'
                            : '负债设置',
                        children: [
                          MoneyPlainFormRow(
                            label: '信用额度',
                            currency: _currency,
                            controller: _creditLimitController,
                            hintText: '请输入信用额度（可选）',
                            validator: (text) =>
                                validateOptionalNonNegativeMoneyText(
                                  text,
                                  currency: _currency,
                                ),
                          ),
                          if (formState.kind == AccountProfileKind.credit) ...[
                            BillingRepaymentDayPlainFields(
                              billingDay: formState.billingDay,
                              repaymentDay: formState.repaymentDay,
                              onSelectBillingDay: () => _pickMonthlyDay(
                                title: '选择出账日',
                                selectedDay: formState.billingDay,
                                onChanged: notifier.setBillingDay,
                              ),
                              onSelectRepaymentDay: () => _pickMonthlyDay(
                                title: '选择还款日',
                                selectedDay: formState.repaymentDay,
                                onChanged: notifier.setRepaymentDay,
                              ),
                            ),
                            AppPlainSwitchRow(
                              label: '出账日计入下期',
                              value: formState.billingDayToNext,
                              onChanged: notifier.setBillingDayToNext,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showGroupSheet(
    List<AssetViewGroup> groups,
    ValueChanged<String?> onSelected,
  ) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: const Text('未分组'),
              onTap: () => Navigator.of(sheetContext).pop(''),
            ),
            for (final group in groups)
              ListTile(
                title: Text(group.name),
                onTap: () => Navigator.of(sheetContext).pop(group.id),
              ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    onSelected(selected.isEmpty ? null : selected);
  }

  Future<void> _pickMonthlyDay({
    required String title,
    required int? selectedDay,
    required ValueChanged<int?> onChanged,
  }) async {
    final selected = await showAppDayOfMonthPicker(
      context: context,
      title: title,
      selectedDay: selectedDay,
      maxDay: 28,
    );
    if (!mounted) return;
    onChanged(selected);
  }

  void _setKind(AccountProfileKind kind) {
    ref
        .read(
          accountFormViewModelProvider(
            widget.accountId,
            viewId: widget.viewId,
          ).notifier,
        )
        .setKind(kind);
    if (!isLiabilityAccountKind(kind)) {
      syncTextControllerText(_creditLimitController, '');
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final formState = ref
        .read(
          accountFormViewModelProvider(widget.accountId, viewId: widget.viewId),
        )
        .requireValue!;
    final iconRef = BusinessIconScope.of(
      context,
    ).canonicalizeIconRef(formState.iconKey, BusinessIconType.account);
    final rate =
        _pinned ??
        (_currency == ledgerBaseCurrency
            ? null
            : referenceRate(
                original: _currency,
                base: ledgerBaseCurrency,
                asOf: DateTime.now(),
                quotes: ref.read(bookingQuotesProvider).value?.quotes ?? {},
              )?.rate);

    final outcome = await ref
        .read(
          accountFormViewModelProvider(
            widget.accountId,
            viewId: widget.viewId,
          ).notifier,
        )
        .submit(
          currency: _currency,
          bookingRates: rate == null
              ? null
              : BookingRates(ledgerBaseCurrency, {_currency: rate}),
          nameText: _nameController.text,
          openingBalanceText: _openingBalanceController.text,
          creditLimitText: _creditLimitController.text,
          noteText: _noteController.text,
          iconRef: iconRef,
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

class _AccountFormHeader extends StatelessWidget {
  const _AccountFormHeader({
    required this.title,
    required this.submitting,
    required this.onSave,
  });

  final String title;
  final bool submitting;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    return AppPageHeader(
      title: title,
      onBack: () => context.pop(),
      actions: [
        AppHeaderTextButton(
          label: '保存',
          onPressed: onSave,
          loading: submitting,
        ),
      ],
    );
  }
}

class _AccountKindTabs extends StatelessWidget {
  const _AccountKindTabs({required this.kind, required this.onChanged});

  final AccountProfileKind kind;
  final ValueChanged<AccountProfileKind> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _AccountKindTab(
            label: '应收',
            selected: kind == AccountProfileKind.receivable,
            onTap: () => onChanged(AccountProfileKind.receivable),
          ),
          _AccountKindTab(
            label: '应付',
            selected: kind == AccountProfileKind.payable,
            onTap: () => onChanged(AccountProfileKind.payable),
          ),
          _AccountKindTab(
            label: '资金',
            selected: kind == AccountProfileKind.fund,
            onTap: () => onChanged(AccountProfileKind.fund),
          ),
          _AccountKindTab(
            label: '信用',
            selected: kind == AccountProfileKind.credit,
            onTap: () => onChanged(AccountProfileKind.credit),
          ),
          _AccountKindTab(
            label: '贷款',
            selected: kind == AccountProfileKind.loan,
            onTap: () => onChanged(AccountProfileKind.loan),
          ),
          _AccountKindTab(
            label: '报销',
            selected: kind == AccountProfileKind.reimbursement,
            onTap: () => onChanged(AccountProfileKind.reimbursement),
          ),
          _AccountKindTab(
            label: '预付',
            selected: kind == AccountProfileKind.prepaidExpense,
            onTap: () => onChanged(AccountProfileKind.prepaidExpense),
          ),
          _AccountKindTab(
            label: '预收',
            selected: kind == AccountProfileKind.deferredIncome,
            onTap: () => onChanged(AccountProfileKind.deferredIncome),
          ),
        ],
      ),
    );
  }
}

class _AccountKindTab extends StatelessWidget {
  const _AccountKindTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textStyles = context.appTextStyles;
    return SizedBox(
      width: AppSpacing.space48 + AppSpacing.space16,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
              child: Text(
                label,
                style: textStyles
                    .segmentedControlLabel(selected: selected)
                    .copyWith(
                      color: selected
                          ? colors.primary
                          : colors.onSurfaceVariant,
                    ),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: selected ? AppSpacing.space32 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: selected ? colors.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(AppRadius.radiusSm),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
