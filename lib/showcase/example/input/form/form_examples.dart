import 'package:smartflow/showcase/catalog/showcase_example.dart';

import 'controlled_form_field/controlled_form_field_preview.dart';
import 'dropdown_form_field/dropdown_form_field_preview.dart';
import 'form_section/form_section_preview.dart';
import 'plain_form_section/plain_form_section_preview.dart';
import 'plain_text_form_field/plain_text_form_field_preview.dart';
import 'text_form_field/text_form_field_preview.dart';

final formsExamples = <ShowcaseExample>[
  ShowcaseExample(
    id: 'formFields',
    category: '表单',
    title: '表单字段',
    componentNames: 'AppTextFormField',
    keywords: ['输入框', '文本'],
    description: '编辑带有标签和输入提示的文本。',
    previewBuilder: (_) => const TextFormFieldPreview(),
  ),
  ShowcaseExample(
    id: 'formSection',
    category: '表单',
    title: '表单分组',
    componentNames: 'AppFormSection',
    keywords: ['布局', '表单', '分组', '说明'],
    description: '布局、表单、分组的呈现与交互。',
    previewBuilder: (_) => const FormSectionPreview(),
    previewOnPage: true,
  ),
  ShowcaseExample(
    id: 'dropdownFormField',
    category: '表单',
    title: '下拉表单字段',
    componentNames: 'AppDropdownFormField',
    keywords: ['下拉', '选择'],
    description: '选择下拉列表中的表单值。',
    previewBuilder: (_) => const DropdownFormFieldPreview(),
  ),
  ShowcaseExample(
    id: 'plainTextFormField',
    category: '表单',
    title: '无装饰文本字段',
    componentNames: 'AppPlainTextFormField',
    keywords: ['无装饰', '只读'],
    description: '在紧凑布局中显示只读内容。',
    previewBuilder: (_) => const PlainTextFormFieldPreview(),
  ),
  ShowcaseExample(
    id: 'plainFormSection',
    category: '表单',
    title: '无装饰表单分组',
    componentNames: 'AppPlainFormSection',
    keywords: ['表单', '分组'],
    description: '以统一间距排列字段。',
    previewBuilder: (_) => const PlainFormSectionPreview(),
  ),
  ShowcaseExample(
    id: 'controlledFormField',
    category: '表单',
    title: '受控表单字段',
    componentNames: 'AppControlledFormField',
    keywords: ['受控', '重置'],
    description: '切换选项，使用重置恢复初始值。',
    previewBuilder: (_) => const ControlledFormFieldPreview(),
  ),
];
