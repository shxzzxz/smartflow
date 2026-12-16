import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/form/app_form_field.dart';
import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';

class FormFieldsPreview extends StatefulWidget {
  const FormFieldsPreview({super.key});
  @override
  State<FormFieldsPreview> createState() => _FormFieldsPreviewState();
}

class _FormFieldsPreviewState extends State<FormFieldsPreview> {
  final _inputController = TextEditingController(text: '输入内容');
  final _readOnlyInputController = TextEditingController(text: '只读内容');
  var _selectedOption = '选项一';

  @override
  void dispose() {
    _inputController.dispose();
    _readOnlyInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _formFieldsPreview();

  Widget _formFieldsPreview() {
    return AppPlainFormSection(
      children: [
        AppTextFormField(
          controller: _inputController,
          labelText: '标准字段',
          hintText: '支持标签和主题输入装饰',
        ),
        AppDropdownFormField<String>(
          value: _selectedOption,
          labelText: '下拉字段',
          items: const [
            DropdownMenuItem(value: '选项一', child: Text('选项一')),
            DropdownMenuItem(value: '选项二', child: Text('选项二')),
          ],
          onChanged: (value) {
            if (value != null) setState(() => _selectedOption = value);
          },
        ),
        AppPlainTextFormField(
          controller: _readOnlyInputController,
          hintText: '无装饰字段',
          readOnly: true,
        ),
      ],
    );
  }
}
