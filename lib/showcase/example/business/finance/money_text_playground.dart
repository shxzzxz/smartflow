import 'package:flutter/material.dart';

import 'package:smartflow/core/money/currency.dart';
import 'package:smartflow/core/money/money.dart';
import 'package:smartflow/feature/shared/presentation/money_semantic.dart';
import 'package:smartflow/feature/shared/theme/finance_text_styles.dart';
import 'package:smartflow/feature/shared/widget/finance/money_text.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class MoneyTextPlayground extends StatefulWidget {
  const MoneyTextPlayground({super.key});

  @override
  State<MoneyTextPlayground> createState() => _MoneyTextPlaygroundState();
}

class _MoneyTextPlaygroundState extends State<MoneyTextPlayground> {
  static const _income = Money(minorUnits: 128000, currency: Currency.cny);
  var _money = _income;
  var _semantic = MoneySemantic.income;
  var _showSign = true;
  var _showCurrency = true;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _money = _income;
      _semantic = MoneySemantic.income;
      _showSign = true;
      _showCurrency = true;
    }),
    preview: MoneyText(
      key: const ValueKey('playground-money'),
      money: _money,
      style: context.financeTextStyles.amountPrimary,
      semantic: _semantic,
      showSign: _showSign,
      showCurrency: _showCurrency,
    ),
    controls: [
      ShowcaseChoice<Money>(
        label: '金额样本',
        property: 'money',
        controlKey: const ValueKey('money-sample'),
        value: _money,
        options: {
          _income: '人民币正值',
          const Money(minorUnits: -6850, currency: Currency.usd): '美元负值',
          const Money(minorUnits: 0, currency: Currency.cny): '人民币零值',
          const Money(minorUnits: 123456789, currency: Currency.jpy): '日元大额',
        },
        onChanged: (value) => setState(() => _money = value),
      ),
      ShowcaseChoice<MoneySemantic>(
        label: '财务语义',
        property: 'semantic',
        value: _semantic,
        options: const {
          MoneySemantic.income: '收入',
          MoneySemantic.expense: '支出',
          MoneySemantic.neutral: '中性',
          MoneySemantic.asset: '资产',
          MoneySemantic.liability: '负债',
          MoneySemantic.equity: '权益',
        },
        onChanged: (value) => setState(() => _semantic = value),
      ),
      ShowcaseToggle(
        label: '显示正号',
        property: 'showSign',
        value: _showSign,
        onChanged: (value) => setState(() => _showSign = value),
      ),
      ShowcaseToggle(
        label: '显示币种',
        property: 'showCurrency',
        value: _showCurrency,
        onChanged: (value) => setState(() => _showCurrency = value),
      ),
    ],
  );
}
