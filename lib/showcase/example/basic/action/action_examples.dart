import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'button_playground.dart';
import 'buttons_preview.dart';

final actionsExamples = <ShowcaseExample>[
  for (final (family, id, title, name, keywords) in const [
    (
      SfButtonFamily.button,
      'buttons',
      '按钮',
      'SfButton',
      [
        '提交按钮',
        '行内操作按钮',
        '加载',
        '填充',
        '描边',
        '文字',
        '柔和',
        '主要按钮',
        '次要按钮',
        '透明按钮',
        '无边框',
        '带描述',
        '玻璃',
        '磨砂',
        '危险',
        'FilledButton',
        'TextButton',
        'OutlinedButton',
      ],
    ),
    (
      SfButtonFamily.icon,
      'iconButton',
      '图标按钮',
      'SfIconButton',
      ['快捷操作', '选中', '工具栏'],
    ),
    (
      SfButtonFamily.floating,
      'floatingActionButton',
      '悬浮按钮',
      'SfFloatingActionButton',
      ['展开', 'FAB', '悬浮操作'],
    ),
    (
      SfButtonFamily.segmented,
      'segmentedControl',
      '分段按钮',
      'SfSegmentedButton / SfSegment',
      ['分段控件', '滑动', '单选', '筛选', '切换'],
    ),
  ])
    ShowcaseExample(
      id: id,
      category: '按钮与操作',
      title: title,
      componentNames: name,
      keywords: keywords,
      description: '调整$title的外观、材质、动效与交互状态。',
      previewBuilder: (_) => ButtonsPreview(family: family),
      previewHasHeadings: true,
      previewOnPage: true,
      playgroundBuilder: (_) => ButtonPlayground(family: family),
    ),
];
