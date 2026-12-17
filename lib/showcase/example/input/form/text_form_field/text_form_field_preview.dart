import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class TextFormFieldPreview extends StatefulWidget {
  const TextFormFieldPreview({super.key});

  @override
  State<TextFormFieldPreview> createState() => _TextFormFieldPreviewState();
}

class _TextFormFieldPreviewState extends State<TextFormFieldPreview> {
  final _inputController = TextEditingController(text: '输入内容');

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppTextFormField(
        controller: _inputController,
        labelText: '标准字段',
        hintText: '支持标签和主题输入装饰',
      ),
    ],
  );
}
