import 'package:smartflow/application/credit/credit_query_api.dart';
import 'package:smartflow/core/money/rounding_mode.dart';
import 'package:smartflow/design_system/design_system.dart';

import '../../../domain/credit/valobj/installment_stage_rule.dart';

const List<SfSelectOption<InterestRatePeriod>> interestRatePeriodOptions = [
  SfSelectOption(value: InterestRatePeriod.annual, label: '年'),
  SfSelectOption(value: InterestRatePeriod.monthly, label: '月'),
  SfSelectOption(value: InterestRatePeriod.daily, label: '日'),
];

const List<SfSelectOption<InstallmentRepaymentMethod>>
installmentRepaymentMethodOptions = [
  SfSelectOption(
    value: InstallmentRepaymentMethod.equalInstallment,
    label: '等额本息',
  ),
  SfSelectOption(
    value: InstallmentRepaymentMethod.equalPrincipal,
    label: '等额本金',
  ),
  SfSelectOption(
    value: InstallmentRepaymentMethod.interestFirst,
    label: '先息后本',
  ),
  SfSelectOption(value: InstallmentRepaymentMethod.flatFee, label: '一次性手续费'),
  SfSelectOption(value: InstallmentRepaymentMethod.custom, label: '自定义'),
];

/// 贷款计算器的自动还款方式；自定义计划需要手工录入，不单列。
const List<SfSelectOption<InstallmentRepaymentMethod>>
loanCalculatorRepaymentMethodOptions = [
  SfSelectOption(
    value: InstallmentRepaymentMethod.equalInstallment,
    label: '等额本息',
  ),
  SfSelectOption(
    value: InstallmentRepaymentMethod.equalPrincipal,
    label: '等额本金',
  ),
  SfSelectOption(
    value: InstallmentRepaymentMethod.interestFirst,
    label: '先息后本',
  ),
  SfSelectOption(value: InstallmentRepaymentMethod.flatFee, label: '一次性手续费'),
];

const List<SfSelectOption<InterestAccrualMethod>> interestAccrualMethodOptions =
    [
      SfSelectOption(value: InterestAccrualMethod.daily, label: '按日计息'),
      SfSelectOption(value: InterestAccrualMethod.monthly, label: '按月计息'),
      SfSelectOption(value: InterestAccrualMethod.annual, label: '按年计息'),
    ];

const List<SfSelectOption<DayCountConvention>> dayCountConventionOptions = [
  SfSelectOption(
    value: DayCountConvention.thirty360,
    label: '月 30 天 / 年 360 天',
  ),
  SfSelectOption(
    value: DayCountConvention.thirty365,
    label: '月 30 天 / 年 365 天',
  ),
];

const List<SfSelectOption<RoundingMode>> roundingModeOptions = [
  SfSelectOption(value: RoundingMode.halfUp, label: '四舍五入'),
  SfSelectOption(value: RoundingMode.halfEven, label: '银行家舍入'),
  SfSelectOption(value: RoundingMode.down, label: '舍去'),
  SfSelectOption(value: RoundingMode.up, label: '进一'),
];

const List<SfSelectOption<InstallmentAmountAlgorithm>>
installmentAmountAlgorithmOptions = [
  SfSelectOption(
    value: InstallmentAmountAlgorithm.nominalRate,
    label: '固定名义期利率',
  ),
  SfSelectOption(
    value: InstallmentAmountAlgorithm.actualRate,
    label: '动态实际期利率',
  ),
  SfSelectOption(value: InstallmentAmountAlgorithm.fixed, label: '指定固定额'),
];
