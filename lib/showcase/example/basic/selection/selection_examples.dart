import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'selection_control_preview.dart';
import 'package:smartflow/showcase/example/basic/selection/grouped_choice_grid_preview.dart';
import 'package:smartflow/showcase/example/basic/selection/segmented_control_playground.dart';
import 'package:smartflow/showcase/example/basic/selection/segmented_control_preview.dart';

final selectionExamples = <ShowcaseExample>[
  for (final entry in const [
    ('switch', '开关', 'AppSwitch'),
    ('checkbox', '复选框', 'Checkbox'),
    ('radio', '单选按钮', 'RadioGroup / Radio'),
    ('slider', '滑块', 'Slider'),
  ])
    ShowcaseExample(
      id: entry.$1,
      category: '选择控件',
      title: entry.$2,
      componentNames: entry.$3,
      keywords: ['选择', '禁用', entry.$2],
      description: '展示${entry.$2}的交互与禁用状态。',
      previewBuilder: (_) => SelectionControlPreview(kind: entry.$1),
    ),
  ShowcaseExample(
    id: 'choiceChips',
    category: '选择控件',
    title: '胶囊选择',
    componentNames: 'AppChoiceChipGroup / AppChoiceChipOption',
    keywords: ['选择', '筛选', '全部', '换行', '等宽', '禁用'],
    description: '用可空选项切回全部险种。等宽布局适合少量短标签。',
    previewBuilder: (_) => const SelectionControlPreview(kind: 'choiceChips'),
    playgroundBuilder: (_) => const ChoiceChipPlayground(),
  ),
  ShowcaseExample(
    id: 'segmentedControl',
    category: '选择控件',
    title: '分段控件',
    componentNames: 'AppSlidingSegmentedControl',
    keywords: ['分段', '切换', '选中', '滑动'],
    description: '通过滑动选中态切换少量互斥选项。',
    previewBuilder: (_) => const SegmentedControlPreview(),
    playgroundBuilder: (_) => const SegmentPlayground(),
  ),
  ShowcaseExample(
    id: 'groupedChoiceGrid',
    category: '选择控件',
    title: '分组选择网格',
    componentNames:
        'AppGroupedChoiceGrid / AppChoiceGridGroup / AppChoiceGridItem',
    keywords: ['分组', '选择', '网格', '自适应', '紧凑'],
    description: '按分组选择交易场景，列数跟随可用宽度和字号变化。',
    previewBuilder: (_) => const GroupedChoiceGridPreview(),
    playgroundBuilder: (_) => const GroupedChoiceGridPlayground(),
  ),
];
