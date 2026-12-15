import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/cascade_multi_select_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/date_picker_panel_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/date_picker_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/month_picker_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/region_picker_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/time_picker_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/picker/tree_select_preview.dart';
import 'tree_select_playground.dart';

final pickersExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'cascadeMultiSelect',
    category: '选择器',
    title: '级联多选',
    componentNames: 'AppCascadeMultiSelect',
    keywords: ['级联', '多选', '层级', '全部', '清除'],
    description: '级联、多选、层级的呈现与交互。',
    previewBuilder: (_) => const CascadeMultiSelectPreview(),
  ),
  ShowcaseExample(
    id: 'regionPicker',
    category: '选择器',
    title: '地址级联选择',
    componentNames: 'AppRegionPickerSheet',
    keywords: ['地址', '地区', '省市区', '级联', '单选'],
    description: '地址、地区、省市区的呈现与交互。',
    previewBuilder: (_) => const RegionPickerPreview(),
  ),
  ShowcaseExample(
    id: 'datePicker',
    category: '选择器',
    title: '日期选择器',
    componentNames: 'AppDatePicker / showAppDatePicker',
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
    componentNames: 'AppTimePicker / showAppTimePicker',
    keywords: ['时间', '选择器'],
    description: '时间、选择器的呈现与交互。',
    previewBuilder: (_) => const TimePickerPreview(),
  ),
  ShowcaseExample(
    id: 'monthPicker',
    category: '选择器',
    title: '月份选择器',
    componentNames: 'AppMonthSelector / showAppMonthPicker',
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
];
