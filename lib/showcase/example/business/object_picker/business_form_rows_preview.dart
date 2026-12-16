import 'package:smartflow/core/money/currency.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/widget/account/account_picker_sheet.dart';
import 'package:smartflow/feature/shared/widget/form/plain_transaction_fields.dart';

import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';

class BusinessFormRowsPreview extends StatefulWidget {
  const BusinessFormRowsPreview({super.key});
  @override
  State<BusinessFormRowsPreview> createState() =>
      _BusinessFormRowsPreviewState();
}

class _BusinessFormRowsPreviewState extends State<BusinessFormRowsPreview> {
  final _termValueController = TextEditingController(text: '12');
  late final List<Account> _sampleAccounts = [
    Account(
      id: 'acc-cash',
      name: '现金账户',
      type: AccountType.asset,
      balance: const Money(minorUnits: 128000, currency: Currency.cny),
      iconKey: 'cash',
    ),
    Account(
      id: 'acc-salary',
      name: '工资卡',
      type: AccountType.asset,
      balance: const Money(minorUnits: 8000000, currency: Currency.cny),
      iconKey: 'boc_debit_card',
    ),
    Account(
      id: 'acc-alipay',
      name: '支付宝',
      type: AccountType.asset,
      balance: const Money(minorUnits: 52000, currency: Currency.cny),
      iconKey: 'alipay',
    ),
  ];
  var _selectedCycle = 0;
  var _selectedTermUnit = 0;
  String? _selectedAccountId = 'acc-cash';

  @override
  void dispose() {
    _termValueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _businessFormRowsPreview();

  Widget _businessFormRowsPreview() {
    return AppPlainFormSection(
      children: [
        AccountPlainFormRow(
          label: '账户',
          account: findAccountById(_selectedAccountId, _sampleAccounts),
          placeholder: '请选择账户',
          selectedId: _selectedAccountId,
          onTap: (onSelected) async {
            final picked = await showAccountPickerSheet(
              context: context,
              accounts: _sampleAccounts,
              selectedId: _selectedAccountId,
            );
            if (picked == null || !mounted) return;
            onSelected(picked);
          },
          onChanged: (value) {
            if (value == null) return;
            setState(() => _selectedAccountId = value);
          },
        ),
        AppPlainSelectMenuFormRow<int>(
          label: '菜单选择',
          value: _selectedCycle,
          options: const [
            AppSelectOption(value: 0, label: '每月'),
            AppSelectOption(value: 1, label: '每周'),
          ],
          onChanged: (value) => setState(() => _selectedCycle = value),
        ),
        ValueWithUnitPlainFormRow<int>(
          label: '数值单位',
          controller: _termValueController,
          unit: _selectedTermUnit,
          unitOptions: const [
            AppSelectOption(value: 0, label: '期'),
            AppSelectOption(value: 1, label: '月'),
          ],
          onUnitChanged: (value) => setState(() => _selectedTermUnit = value),
          hintText: '请输入数值',
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }
}
