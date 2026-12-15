import 'package:smartflow/design_system/showcase/catalog/showcase_example.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/choice_form_rows_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/form_fields_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/form_section_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/plain_rows_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/select_form_row_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/switch_row_preview.dart';
import 'package:smartflow/design_system/showcase/example/basic/form/text_form_row_preview.dart';

final formsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'formFields',
    category: '输入与表单',
    title: '表单字段',
    componentNames:
        'AppTextFormField / AppDropdownFormField / AppPlainTextFormField',
    keywords: ['表单', '输入框', '下拉', '校验', '无装饰'],
    description: '表单、输入框、下拉的呈现与交互。',
    previewBuilder: (_) => const FormFieldsPreview(),
  ),
  ShowcaseExample(
    id: 'plainRows',
    category: '输入与表单',
    title: '基础表单行',
    componentNames: 'AppPlainFormRow / AppPlainValueRow / AppPlainValueText',
    keywords: ['表单行', '只读', '值', '布局'],
    description: '表单行、只读、值的呈现与交互。',
    previewBuilder: (_) => const PlainRowsPreview(),
  ),
  ShowcaseExample(
    id: 'textFormRow',
    category: '输入与表单',
    title: '文本输入行',
    componentNames: 'AppPlainTextFormRow / AppPlainTextAreaFormRow',
    keywords: ['输入', '文本框', '多行', '段落', '必填', '只读', '错误', '禁用'],
    description: '输入、文本框、多行的呈现与交互。',
    previewBuilder: (_) => const TextFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'selectFormRow',
    category: '输入与表单',
    title: '选择行',
    componentNames: 'AppPlainSelectFormRow',
    keywords: ['选择', '选项', '占位', '禁用'],
    description: '选择、选项、占位的呈现与交互。',
    previewBuilder: (_) => const SelectFormRowPreview(),
  ),
  ShowcaseExample(
    id: 'choiceFormRows',
    category: '输入与表单',
    title: '菜单与分段表单行',
    componentNames: 'AppPlainSelectMenuFormRow / AppPlainSegmentedFormRow',
    keywords: ['选择', '菜单', '分段', '校验', '禁用'],
    description: '选择、菜单、分段的呈现与交互。',
    previewBuilder: (_) => const ChoiceFormRowsPreview(),
  ),
  ShowcaseExample(
    id: 'switchRow',
    category: '输入与表单',
    title: '开关行',
    componentNames: 'AppSwitch / AppPlainSwitchRow',
    keywords: ['开关', '开启', '关闭', '描述', '禁用'],
    description: '开关、开启、关闭的呈现与交互。',
    previewBuilder: (_) => const SwitchRowPreview(),
  ),
  ShowcaseExample(
    id: 'formSection',
    category: '输入与表单',
    title: '表单分组',
    componentNames: 'AppFormSection',
    keywords: ['布局', '表单', '分组', '说明'],
    description: '布局、表单、分组的呈现与交互。',
    previewBuilder: (_) => const FormSectionPreview(),
    previewOnPage: true,
  ),
];
