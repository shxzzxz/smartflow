import '../../../application/shared/app_settings_store.dart';
import 'package:smartflow/design_system/design_system.dart';

const calendarHeatMetricOptions = <SfSelectOption<CalendarHeatMetric>>[
  SfSelectOption(value: CalendarHeatMetric.expense, label: '支出'),
  SfSelectOption(value: CalendarHeatMetric.income, label: '收入'),
  SfSelectOption(value: CalendarHeatMetric.net, label: '净收入'),
];
