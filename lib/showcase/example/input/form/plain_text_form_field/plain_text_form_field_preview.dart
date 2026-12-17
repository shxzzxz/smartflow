import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainTextFormFieldPreview extends StatefulWidget {
  const PlainTextFormFieldPreview({super.key});

  @override
  State<PlainTextFormFieldPreview> createState() =>
      _PlainTextFormFieldPreviewState();
}

class _PlainTextFormFieldPreviewState extends State<PlainTextFormFieldPreview> {
  final _readOnlyInputController = TextEditingController(text: '只读内容');

  @override
  void dispose() {
    _readOnlyInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppPlainTextFormField(
        controller: _readOnlyInputController,
        hintText: '无装饰字段',
        readOnly: true,
      ),
    ],
  );
}
