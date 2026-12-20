import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/design_system.dart';

const cashflowPeriodMetricOptions = <SfSelectOption<CashflowPeriodMetric>>[
  SfSelectOption(value: CashflowPeriodMetric.periodDelta, label: '同期增减'),
  SfSelectOption(value: CashflowPeriodMetric.periodRatio, label: '同期占比'),
  SfSelectOption(value: CashflowPeriodMetric.previousMonthRatio, label: '上月占比'),
];
