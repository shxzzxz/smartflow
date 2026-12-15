import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../application/credit/credit_query_api.dart';
import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/form/app_form_section.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/action/app_submit_button.dart';
import 'package:smartflow/design_system/widget/navigation/app_tab_swipe_region.dart';
import '../../shared/view_model/ui_action_outcome.dart';
import '../view_model/loan_configuration_view_model.dart';
import '../widget/installment_terms_editor.dart';
import '../widget/loan_basic_info_fields.dart';
import '../widget/loan_calculator_action_button.dart';
import 'loan_comparison_page.dart';
import 'loan_change_page.dart';
import 'loan_plan_page.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class LoanConfigurationPage extends ConsumerStatefulWidget {
  const LoanConfigurationPage({
    this.initial,
    this.selection = false,
    this.installment,
    super.key,
  });
  final LoanConfiguration? initial;
  final bool selection;
  final InstallmentConfigurationDraft? installment;

  @override
  ConsumerState<LoanConfigurationPage> createState() =>
      _LoanConfigurationPageState();
}

class _LoanConfigurationPageState extends ConsumerState<LoanConfigurationPage>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late final _tabs = TabController(
    length: 2,
    vsync: this,
    initialIndex: widget.initial?.advanced == true ? 1 : 0,
  );
  late final _principalController = TextEditingController(
    text:
        widget.installment?.principal?.format() ??
        widget.initial?.principal.format(),
  );

  LoanConfigurationViewModelProvider get _provider =>
      loanConfigurationViewModelProvider(
        initial: widget.initial,
        selection: widget.selection,
        installment: widget.installment,
      );

  @override
  void dispose() {
    _tabs.dispose();
    _principalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final notifier = ref.read(_provider.notifier);
    ref.listen(_provider.select((value) => value.advanced), (_, advanced) {
      final index = advanced ? 1 : 0;
      if (_tabs.index != index) _tabs.animateTo(index);
    });
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '贷款配置',
              actions: [
                if (state.canUseCalculatorActions) ...[
                  LoanCalculatorActionButton.compare(
                    onPressed: () => _submit(
                      notifier,
                      false,
                      destination: _LoanDestination.comparison,
                    ),
                  ),
                  LoanCalculatorActionButton.change(
                    onPressed: () => _submit(
                      notifier,
                      false,
                      destination: _LoanDestination.changes,
                    ),
                  ),
                ],
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space16,
              ),
              child: TabBar(
                controller: _tabs,
                labelStyle: context.appTextStyles.formValueEmphasis,
                unselectedLabelStyle: context.appTextStyles.formValue,
                onTap: (index) => _selectAdvanced(index == 1),
                tabs: const [
                  Tab(text: '基础配置'),
                  Tab(text: '高级配置'),
                ],
              ),
            ),
            Expanded(
              child: AppTabSwipeRegion<bool>(
                values: const [false, true],
                selected: state.advanced,
                onChanged: _selectAdvanced,
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space16,
                      AppSpacing.space12,
                      AppSpacing.space16,
                      AppSpacing.space24,
                    ),
                    children: [
                      if (state.canSelectProduct) ...[
                        AppFormSection(
                          children: [
                            AppPlainSelectFormRow<String>(
                              label: '产品模板',
                              value: state.productName,
                              placeholder: '请选择',
                              onTap: (_) => _pickProduct(notifier),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.space12),
                      ],
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: AppSpacing.space12,
                        ),
                        child: AppFormSection(
                          title: '贷款',
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.space16,
                            vertical: AppSpacing.space8,
                          ),
                          children: [
                            if (state.installment?.basicInfoReadOnly == true)
                              LoanBasicInfoFields.readOnly(
                                principal: state.installment!.principal!,
                                currency: state.currency,
                                borrowingDate: state.borrowingDate,
                              )
                            else
                              LoanBasicInfoFields(
                                principalController: _principalController,
                                currency: state.currency,
                                borrowingDate: state.borrowingDate,
                                onBorrowingDateChanged:
                                    notifier.setBorrowingDate,
                              ),
                          ],
                        ),
                      ),
                      InstallmentTermsEditor(
                        currency: state.currency,
                        mode: state.installment == null
                            ? InstallmentTermsEditorMode.calculator
                            : InstallmentTermsEditorMode.contract,
                        value: state.terms,
                        onChanged: notifier.setTerms,
                        borrowingDate: state.borrowingDate,
                        showAdvanced: state.advanced,
                        planAction: AppSubmitButton(
                          label: state.submitLabel,
                          onPressed: () => _submit(notifier, state.selection),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectAdvanced(bool advanced) {
    FocusScope.of(context).unfocus();
    ref.read(_provider.notifier).setAdvanced(advanced);
  }

  Future<void> _pickProduct(LoanConfigurationViewModel notifier) async {
    final outcome = await notifier.loadProducts();
    if (!mounted) return;
    switch (outcome) {
      case UiActionFailure(:final error):
        _showError(error.message);
      case UiActionSuccess(:final value):
        final product = await showModalBottomSheet<InstallmentProductReadModel>(
          context: context,
          showDragHandle: true,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                const ListTile(
                  title: Text('选择产品模板'),
                  subtitle: Text('加载产品规则后，填写本次贷款的金额、期限和利率'),
                ),
                if (value.isEmpty) const ListTile(title: Text('暂无可用的产品模板')),
                for (final product in value)
                  ListTile(
                    title: Text(product.name),
                    onTap: () => Navigator.of(context).pop(product),
                  ),
              ],
            ),
          ),
        );
        if (mounted && product != null) notifier.selectProduct(product);
    }
  }

  Future<void> _submit(
    LoanConfigurationViewModel notifier,
    bool selection, {
    _LoanDestination destination = _LoanDestination.plan,
  }) async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    if (widget.installment != null) {
      final outcome = await notifier.submitInstallment(
        _principalController.text,
      );
      if (!mounted) return;
      switch (outcome) {
        case UiActionFailure(:final error):
          _showError(error.message);
        case UiActionSuccess(:final value):
          Navigator.of(context).pop(value);
      }
      return;
    }
    final outcome = await notifier.submit(_principalController.text);
    if (!mounted) return;
    switch (outcome) {
      case UiActionFailure(:final error):
        _showError(error.message);
      case UiActionSuccess(:final value):
        if (selection) {
          Navigator.of(context).pop(value);
        } else {
          await Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) => switch (destination) {
                _LoanDestination.plan => LoanPlanPage(configuration: value),
                _LoanDestination.comparison => LoanComparisonPage(
                  initial: value,
                ),
                _LoanDestination.changes => LoanChangePage(initial: value),
              },
            ),
          );
        }
    }
  }

  void _showError(String message) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}

enum _LoanDestination { plan, comparison, changes }
