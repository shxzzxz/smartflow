import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';
import 'package:smartflow/design_system/widget/form/app_plain_text_area_form_row.dart';

class TextFormRowPreview extends StatefulWidget {
  const TextFormRowPreview({super.key});
  @override
  State<TextFormRowPreview> createState() => _TextFormRowPreviewState();
}

class _TextFormRowPreviewState extends State<TextFormRowPreview> {
  final _inputController = TextEditingController(text: '输入内容');
  final _integerController = TextEditingController(text: '12');
  final _requiredInputController = TextEditingController();
  final _readOnlyInputController = TextEditingController(text: '只读内容');
  final _errorInputController = TextEditingController();
  final _disabledInputController = TextEditingController(text: '禁用内容');
  final _paragraphController = TextEditingController();
  final _limitedParagraphController = TextEditingController();

  @override
  void dispose() {
    _disabledInputController.dispose();
    _errorInputController.dispose();
    _inputController.dispose();
    _integerController.dispose();
    _limitedParagraphController.dispose();
    _paragraphController.dispose();
    _readOnlyInputController.dispose();
    _requiredInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _textFormRowPreview();

  Widget _textFormRowPreview() {
    return AppPlainFormSection(
      children: [
        AppPlainTextFormRow(
          label: '默认状态',
          controller: _inputController,
          hintText: '请输入内容',
        ),
        AppPlainIntegerFormRow(
          label: '数量',
          controller: _integerController,
          hintText: '请输入整数',
        ),
        AppPlainTextFormRow(
          label: '必填状态',
          controller: _requiredInputController,
          requiredIndicator: true,
          hintText: '请输入内容',
          supportingText: '带必填标识与辅助说明',
        ),
        AppPlainTextFormRow(
          label: '只读状态',
          controller: _readOnlyInputController,
          readOnly: true,
        ),
        AppPlainTextFormRow(
          label: '错误状态',
          controller: _errorInputController,
          hintText: '请输入内容',
          validator: (_) => '输入错误',
          autovalidateMode: AutovalidateMode.always,
        ),
        AppPlainTextFormRow(
          label: '禁用状态',
          controller: _disabledInputController,
          enabled: false,
        ),
        const SizedBox(height: AppSpacing.space8),
        AppPlainTextAreaFormRow(
          label: '多行说明',
          controller: _paragraphController,
          hintText: '填写一段说明，支持换行',
          layout: AppPlainFormRowLayout.vertical,
        ),
        const SizedBox(height: AppSpacing.space8),
        AppPlainTextAreaFormRow(
          label: '字数限制',
          controller: _limitedParagraphController,
          hintText: '最多填写100字',
          maxLength: 100,
          layout: AppPlainFormRowLayout.vertical,
        ),
      ],
    );
  }
}
