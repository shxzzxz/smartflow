import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'choice_grid/choice_grid_preview.dart';
import 'cascade_multi_select/cascade_multi_select_preview.dart';
import 'date_picker/date_picker_preview.dart';
import 'date_picker_panel/date_picker_panel_preview.dart';
import 'date_range_picker/date_range_picker_preview.dart';
import 'datetime_picker/datetime_picker_preview.dart';
import 'day_of_month_picker/day_of_month_picker_preview.dart';
import 'month_picker/month_picker_preview.dart';
import 'region_picker/region_picker_preview.dart';
import 'time_picker/time_picker_preview.dart';
import 'tree_select/tree_select_playground.dart';
import 'tree_select/tree_select_preview.dart';
import 'year_picker/year_picker_preview.dart';

final pickersExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'groupedChoiceGrid',
    category: '选择器',
    title: '分组选择网格',
    componentNames: 'SfChoiceGrid / SfChoiceGridGroup / SfChoiceGridItem',
    keywords: ['分组', '选择', '网格', '自适应', '紧凑'],
    description: '按分组选择交易场景，列数跟随可用宽度和字号变化。',
    previewBuilder: (_) => const GroupedChoiceGridPreview(),
    playgroundBuilder: (_) => const GroupedChoiceGridPlayground(),
  ),
  ShowcaseExample(
    id: 'cascadeMultiSelect',
    category: '选择器',
    title: '级联多选',
    componentNames:
        'showAppCascadeMultiSelectSheet / AppCascadeSelectionNode / AppCascadeSelectionSection',
    keywords: ['级联', '多选', '层级', '全部', '清除'],
    description: '级联、多选、层级的呈现与交互。',
    previewBuilder: (_) => const CascadeMultiSelectPreview(),
  ),
  ShowcaseExample(
    id: 'regionPicker',
    category: '选择器',
    title: '地址级联选择',
    componentNames: 'AppRegionPickerSheet / showAppRegionPickerSheet',
    keywords: ['地址', '地区', '省市区', '级联', '单选'],
    description: '地址、地区、省市区的呈现与交互。',
    previewBuilder: (_) => const RegionPickerPreview(),
  ),
  ShowcaseExample(
    id: 'datePicker',
    category: '选择器',
    title: '日期选择器',
    componentNames: 'AppDatePickerDialog / showAppDatePicker',
    keywords: ['日期', '选择器'],
    description: '日期、选择器的呈现与交互。',
    previewBuilder: (_) => const DatePickerPreview(),
  ),
  ShowcaseExample(
    id: 'datePickerPanel',
    category: '选择器',
    title: '日期面板',
    componentNames: 'AppDatePickerPanel',
    keywords: ['日期', '面板', '范围', '月份', '年份', '宫格'],
    description: '日期、面板、范围的呈现与交互。',
    previewBuilder: (_) => const DatePickerPanelPreview(),
  ),
  ShowcaseExample(
    id: 'timePicker',
    category: '选择器',
    title: '时间选择器',
    componentNames: 'AppTimePickerDialog / showAppTimePicker',
    keywords: ['时间', '选择器'],
    description: '时间、选择器的呈现与交互。',
    previewBuilder: (_) => const TimePickerPreview(),
  ),
  ShowcaseExample(
    id: 'monthPicker',
    category: '选择器',
    title: '月份选择器',
    componentNames: 'AppMonthPickerDialog / showAppMonthPicker',
    keywords: ['月份', '选择器'],
    description: '月份、选择器的呈现与交互。',
    previewBuilder: (_) => const MonthPickerPreview(),
  ),
  ShowcaseExample(
    id: 'treeSelect',
    category: '选择器',
    title: '树形选择',
    componentNames: 'AppTreeSelect / TreeNode',
    keywords: ['树形', '泛型', '选择', '展开', '禁用'],
    description: '使用通用节点展示多层树、独立展开与受控选择。',
    previewBuilder: (_) => const TreeSelectPreview(),
    playgroundBuilder: (_) => const TreeSelectPlayground(),
  ),
  ShowcaseExample(
    id: 'yearPicker',
    category: '选择器',
    title: '年份选择器',
    componentNames: 'AppYearPickerDialog / showAppYearPicker',
    keywords: ['选择年份'],
    description: '选择年份并查看选中值。',
    previewBuilder: (_) => const YearPickerPreview(),
  ),
  ShowcaseExample(
    id: 'dayOfMonthPicker',
    category: '选择器',
    title: '每月日期选择器',
    componentNames: 'AppDayOfMonthPickerDialog / showAppDayOfMonthPicker',
    keywords: ['选择每月日期'],
    description: '选择每月日期并查看选中值。',
    previewBuilder: (_) => const DayOfMonthPickerPreview(),
  ),
  ShowcaseExample(
    id: 'dateTimePicker',
    category: '选择器',
    title: '日期时间选择器',
    componentNames: 'AppDateTimePickerDialog / showAppDateTimePicker',
    keywords: ['选择日期时间'],
    description: '选择日期时间并查看选中值。',
    previewBuilder: (_) => const DateTimePickerPreview(),
  ),
  ShowcaseExample(
    id: 'dateRangePicker',
    category: '选择器',
    title: '日期范围选择器',
    componentNames: 'AppDateRangePickerDialog / showAppDateRangePicker',
    keywords: ['选择日期范围'],
    description: '选择日期范围并查看选中值。',
    previewBuilder: (_) => const DateRangePickerPreview(),
  ),
];
