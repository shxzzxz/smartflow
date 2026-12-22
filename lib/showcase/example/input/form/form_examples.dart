import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/catalog/showcase_example.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

part 'form_section/form_section_preview.dart';
part 'form_item/form_item_preview.dart';
part 'text_field/text_field_preview.dart';
part 'select_field/select_field_preview.dart';
part 'search_field/search_field_preview.dart';

final formsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'formSection',
    category: '表单',
    title: '表单分组',
    componentNames: 'SfFormSection / SfControlledFormField',
    keywords: ['受控', '校验', '重置', '材质', '分隔线'],
    description: '统一分组布局，验证并重置表单。',
    previewOnPage: true,
    previewBuilder: (_) => const _SectionExamples(),
    playgroundBuilder: (_) => const _SectionPlayground(),
  ),
  ShowcaseExample(
    id: 'formItem',
    category: '表单',
    title: '表单项',
    componentNames: 'SfFormItem',
    keywords: ['表单行', '开关', '只读', '胶囊', '分段'],
    description: '切换标签布局、辅助说明和行内控件。',
    previewBuilder: (_) => const _ItemExamples(),
    playgroundBuilder: (_) => const _ItemPlayground(),
  ),
  ShowcaseExample(
    id: 'textField',
    category: '表单',
    title: '文本输入',
    componentNames: 'SfTextField',
    keywords: ['输入框', '整数', '密码', '多行', '计数'],
    description: '编辑文本、整数和密码，限制输入长度。',
    previewBuilder: (_) => const _TextExamples(),
    playgroundBuilder: (_) => const _TextPlayground(),
  ),
  ShowcaseExample(
    id: 'selectField',
    category: '表单',
    title: '选择输入',
    componentNames: 'SfSelectField',
    keywords: ['下拉', '菜单', '外部选择器', '日期'],
    description: '从菜单或选择器填入字段值。',
    previewBuilder: (_) => const _SelectExamples(),
    playgroundBuilder: (_) => const _SelectPlayground(),
  ),
  ShowcaseExample(
    id: 'searchField',
    category: '表单',
    title: '搜索框',
    componentNames: 'SfSearchField',
    keywords: ['搜索', '取消', '清除'],
    description: '聚焦搜索、清空和取消。',
    previewBuilder: (_) => const _SearchExamples(),
    playgroundBuilder: (_) => const _SearchPlayground(),
  ),
];

class _Panel extends StatefulWidget {
  const _Panel({
    required this.preview,
    required this.common,
    required this.appearance,
    required this.behavior,
    this.onPage = false,
  });
  final Widget preview;
  final List<Widget> common, appearance, behavior;
  final bool onPage;
  @override
  State<_Panel> createState() => _PanelState();
}

class _PanelState extends State<_Panel> {
  int index = 0;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: widget.preview,
    previewOnPage: widget.onPage,
    controlTabs: Padding(
      padding: const EdgeInsets.all(AppSpacing.space12),
      child: SfSegmentedButton<int>(
        layout: SfSegmentLayout.expanded,
        segments: const [
          SfSegment(value: 0, label: '常用'),
          SfSegment(value: 1, label: '外观'),
          SfSegment(value: 2, label: '交互'),
        ],
        selected: index,
        onChanged: (next) => setState(() => index = next),
      ),
    ),
    controls: [widget.common, widget.appearance, widget.behavior][index],
  );
}

Widget _choice<T>(
  String label,
  String property,
  T value,
  Map<T, String> options,
  ValueChanged<T> change,
) => ShowcaseChoice<T>(
  label: label,
  property: property,
  value: value,
  options: options,
  onChanged: change,
  controlKey: ValueKey('form-$property'),
);
Widget _toggle(
  String label,
  String property,
  bool value,
  ValueChanged<bool> change,
) => ShowcaseToggle(
  label: label,
  property: property,
  value: value,
  onChanged: change,
);
const _layouts = {SfFormLayout.horizontal: '左右', SfFormLayout.vertical: '上下'};
const _sizes = {
  SfFieldSize.small: '小',
  SfFieldSize.medium: '中',
  SfFieldSize.large: '大',
};
const _variants = {
  SfFieldVariant.plain: '无底色',
  SfFieldVariant.filled: '填充',
  SfFieldVariant.outlined: '描边',
};
const _fieldVariants = {SfFieldVariant.auto: '自动', ..._variants};
const _alignments = {
  TextAlign.start: '起始',
  TextAlign.center: '居中',
  TextAlign.end: '末尾',
};
const _clearModes = {
  SfClearButtonMode.never: '隐藏',
  SfClearButtonMode.focused: '聚焦时',
  SfClearButtonMode.always: '有内容时',
};
