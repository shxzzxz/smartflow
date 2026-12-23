import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'choice_grid/choice_grid_preview.dart';
import 'cascade_multi_select/cascade_multi_select_preview.dart';
import 'cascade_playground.dart';
import 'date_picker/date_picker_preview.dart';
import 'picker_preview.dart';
import 'time_picker/time_picker_preview.dart';
import 'tree_select/tree_select_playground.dart';
import 'tree_select/tree_select_preview.dart';

final pickersExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'picker',
    category: '选择器',
    title: '滚轮选择器',
    componentNames: 'SfPicker / SfPickerOption / SfPickerColumn',
    keywords: ['滚轮', '数字', '单列', '联动', '多列'],
    description: '',
    previewBuilder: (_) => const PickerPreview(),
    playgroundBuilder: (_) => const PickerPlayground(),
  ),
  ShowcaseExample(
    id: 'groupedChoiceGrid',
    category: '选择器',
    title: '分组选择网格',
    componentNames: 'SfChoiceGrid / SfChoiceGridGroup / SfChoiceGridItem',
    keywords: ['分组', '选择', '网格', '自适应', '紧凑'],
    description: '',
    previewBuilder: (_) => const GroupedChoiceGridPreview(),
    playgroundBuilder: (_) => const GroupedChoiceGridPlayground(),
  ),
  ShowcaseExample(
    id: 'cascade',
    category: '选择器',
    title: '级联选择',
    componentNames: 'SfCascader / SfPickerOption',
    keywords: ['级联', '多选', '层级', '全部', '清除'],
    description: '',
    previewBuilder: (_) => const CascadeMultiSelectPreview(),
    playgroundBuilder: (_) => const CascadePlayground(),
  ),
  ShowcaseExample(
    id: 'datePicker',
    category: '选择器',
    title: '日期选择器',
    componentNames: 'SfDatePicker',
    keywords: ['日期', '范围', '月份', '年份', '日期时间'],
    description: '日历、滚轮、日期范围与日期时间组合。',
    previewBuilder: (_) => const DatePickerPreview(),
    playgroundBuilder: (_) => const DatePickerPlayground(),
  ),
  ShowcaseExample(
    id: 'timePicker',
    category: '选择器',
    title: '时间选择器',
    componentNames: 'SfTimePicker / SfTimeValue',
    keywords: ['时间', '12小时制', '24小时制', '秒'],
    description: '直接滚动设置时分秒或用确认弹窗选择。',
    previewBuilder: (_) => const TimePickerPreview(),
    playgroundBuilder: (_) => const TimePickerPlayground(),
  ),
  ShowcaseExample(
    id: 'treeSelect',
    category: '选择器',
    title: '树形选择',
    componentNames: 'SfTreeSelect / SfTreeNode',
    keywords: ['树形', '泛型', '选择', '展开', '禁用'],
    description: '',
    previewBuilder: (_) => const TreeSelectPreview(),
    playgroundBuilder: (_) => const TreeSelectPlayground(),
  ),
];
