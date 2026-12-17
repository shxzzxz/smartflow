import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'checkbox/checkbox_preview.dart';
import 'choice_chip_group/choice_chip_group_playground.dart';
import 'choice_chip_group/choice_chip_group_preview.dart';
import 'dropdown/dropdown_preview.dart';
import 'grouped_choice_grid/grouped_choice_grid_preview.dart';
import 'radio/radio_preview.dart';
import 'slider/slider_preview.dart';
import 'switch/switch_preview.dart';

final selectionExamples = <ShowcaseExample>[
  for (final entry in const [
    ('switch', '开关', 'AppSwitch', SwitchPreview()),
    ('checkbox', '复选框', 'Checkbox', CheckboxPreview()),
    ('radio', '单选按钮', 'RadioGroup / Radio', RadioPreview()),
    ('slider', '滑块', 'Slider', SliderPreview()),
  ])
    ShowcaseExample(
      id: entry.$1,
      category: '选择控件',
      title: entry.$2,
      componentNames: entry.$3,
      keywords: ['选择', '禁用', entry.$2],
      description: '展示${entry.$2}的交互与禁用状态。',
      previewBuilder: (_) => entry.$4,
    ),
  ShowcaseExample(
    id: 'choiceChips',
    category: '选择控件',
    title: '胶囊选择',
    componentNames: 'AppChoiceChipGroup / AppChoiceChipOption',
    keywords: ['选择', '筛选', '全部', '换行', '等宽', '禁用'],
    description: '用可空选项切回全部险种。等宽布局适合少量短标签。',
    previewBuilder: (_) => const ChoiceChipGroupPreview(),
    playgroundBuilder: (_) => const ChoiceChipPlayground(),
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
  ShowcaseExample(
    id: 'dropdown',
    category: '选择控件',
    title: '下拉选择',
    componentNames: 'AppDropdown / AppSelectOption',
    keywords: ['下拉', '筛选', '选择粒度'],
    description: '打开下拉菜单切换当前值。',
    previewBuilder: (_) => const DropdownPreview(),
  ),
];
