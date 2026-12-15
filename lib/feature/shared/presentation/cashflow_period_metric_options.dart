import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';

const cashflowPeriodMetricOptions = <AppSelectOption<CashflowPeriodMetric>>[
  AppSelectOption(value: CashflowPeriodMetric.periodDelta, label: '同期增减'),
  AppSelectOption(value: CashflowPeriodMetric.periodRatio, label: '同期占比'),
  AppSelectOption(
    value: CashflowPeriodMetric.previousMonthRatio,
    label: '上月占比',
  ),
];
