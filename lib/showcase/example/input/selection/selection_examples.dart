import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'checkbox/checkbox_preview.dart';
import 'chip/chip_preview.dart';
import 'selection_playground.dart';
import 'choice_chip_group/choice_chip_group_playground.dart';
import 'choice_chip_group/choice_chip_group_preview.dart';
import 'radio/radio_preview.dart';
import 'slider/slider_preview.dart';
import 'stepper/stepper_preview.dart';
import 'switch/switch_preview.dart';

final selectionExamples = <ShowcaseExample>[
  for (final entry in const [
    ('switch', '开关', 'SfSwitch', SwitchPreview()),
    ('checkbox', '复选框', 'SfCheckbox', CheckboxPreview()),
    ('radio', '单选按钮', 'SfRadio / RadioGroup', RadioPreview()),
    ('slider', '滑块', 'SfSlider', SliderPreview()),
    ('stepper', '数字步进器', 'SfStepper', StepperPreview()),
    ('chip', '胶囊', 'SfChip', ChipPreview()),
  ])
    ShowcaseExample(
      id: entry.$1,
      category: '选择控件',
      title: entry.$2,
      componentNames: entry.$3,
      keywords: ['选择', '禁用', entry.$2],
      description: '展示${entry.$2}的交互与禁用状态。',
      previewBuilder: (_) => entry.$4,
      playgroundBuilder: (_) => SelectionPlayground(kind: entry.$1),
    ),
  ShowcaseExample(
    id: 'choiceChips',
    category: '选择控件',
    title: '胶囊选择组',
    componentNames: 'SfChipGroup / SfChipOption',
    keywords: ['选择', '筛选', '全部', '多选', '折叠', '横滑', '换行', '等宽', '禁用'],
    description: '用可空选项切回全部险种。等宽布局适合少量短标签。',
    previewBuilder: (_) => const ChoiceChipGroupPreview(),
    playgroundBuilder: (_) => const ChoiceChipPlayground(),
  ),
];
