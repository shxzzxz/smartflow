import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'plain_choice_chip_form_row/plain_choice_chip_form_row_preview.dart';
import 'plain_form_row/plain_form_row_preview.dart';
import 'plain_integer_form_row/plain_integer_form_row_preview.dart';
import 'plain_segmented_form_row/plain_segmented_form_row_preview.dart';
import 'plain_select_form_row/plain_select_form_row_preview.dart';
import 'plain_select_menu_form_row/plain_select_menu_form_row_preview.dart';
import 'plain_switch_row/plain_switch_row_preview.dart';
import 'plain_text_area_form_row/plain_text_area_form_row_preview.dart';
import 'plain_text_form_row/plain_text_form_row_preview.dart';
import 'plain_value_row/plain_value_row_preview.dart';

final formRowsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'plainRows',
    category: '表单行',
    title: '基础表单行',
    componentNames: 'AppPlainFormRow',
    keywords: ['布局', '内容槽'],
    description: '组合标签、说明和自定义内容。',
    previewBuilder: (_) => const PlainFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'textFormRow',
    category: '表单行',
    title: '文本输入行',
    componentNames: 'AppPlainTextFormRow',
    keywords: ['输入', '文本框', '必填', '只读', '错误', '禁用'],
    description: '对比必填、只读、错误和禁用状态。',
    previewBuilder: (_) => const PlainTextFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'selectFormRow',
    category: '表单行',
    title: '选择行',
    componentNames: 'AppPlainSelectFormRow',
    keywords: ['选择', '选项', '占位', '禁用'],
    description: '选择、选项、占位的呈现与交互。',
    previewBuilder: (_) => const SelectFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'choiceFormRows',
    category: '表单行',
    title: '菜单选择行',
    componentNames: 'AppPlainSelectMenuFormRow',
    keywords: ['菜单', '选择', '校验', '禁用'],
    description: '选择账期并对比校验错误和禁用状态。',
    previewBuilder: (_) => const PlainSelectMenuFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'switchRow',
    category: '表单行',
    title: '开关行',
    componentNames: 'AppSwitch / AppPlainSwitchRow',
    keywords: ['开关', '开启', '关闭', '描述', '禁用'],
    description: '开关、开启、关闭的呈现与交互。',
    previewBuilder: (_) => const SwitchRowPreview(),
  ),
  ShowcaseExample(
    id: 'integerFormRow',
    category: '表单行',
    title: '整数输入行',
    componentNames: 'AppPlainIntegerFormRow',
    keywords: ['数量', '整数'],
    description: '输入数量，查看数字输入限制。',
    previewBuilder: (_) => const PlainIntegerFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'textAreaFormRow',
    category: '表单行',
    title: '多行文本行',
    componentNames: 'AppPlainTextAreaFormRow',
    keywords: ['多行', '说明', '段落'],
    description: '对比自由换行和字数限制。',
    previewBuilder: (_) => const PlainTextAreaFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'segmentedFormRow',
    category: '表单行',
    title: '分段表单行',
    componentNames: 'AppPlainSegmentedFormRow',
    keywords: ['分段', '切换', '单选'],
    description: '切换周期单位，对比分段按钮的禁用状态。',
    previewBuilder: (_) => const PlainSegmentedFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'choiceChipFormRow',
    category: '表单行',
    title: '胶囊选择行',
    componentNames: 'AppPlainChoiceChipFormRow',
    keywords: ['胶囊', '单选', '禁用'],
    description: '通过胶囊标签切换对齐方式。',
    previewBuilder: (_) => const PlainChoiceChipFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'valueRow',
    category: '表单行',
    title: '只读值行',
    componentNames: 'AppPlainValueRow / AppPlainValueText',
    keywords: ['值', '只读', '对齐'],
    description: '对比只读值的左对齐和右对齐。',
    previewBuilder: (_) => const PlainValueRowPreview(),
  ),
];
