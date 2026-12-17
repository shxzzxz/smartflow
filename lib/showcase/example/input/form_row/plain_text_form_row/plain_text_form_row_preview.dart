import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainTextFormRowPreview extends StatefulWidget {
  const PlainTextFormRowPreview({super.key});

  @override
  State<PlainTextFormRowPreview> createState() =>
      _PlainTextFormRowPreviewState();
}

class _PlainTextFormRowPreviewState extends State<PlainTextFormRowPreview> {
  final _inputController = TextEditingController(text: '输入内容');

  final _requiredInputController = TextEditingController();
  final _readOnlyInputController = TextEditingController(text: '只读内容');
  final _errorInputController = TextEditingController();
  final _disabledInputController = TextEditingController(text: '禁用内容');

  @override
  void dispose() {
    _inputController.dispose();
    _requiredInputController.dispose();
    _readOnlyInputController.dispose();
    _errorInputController.dispose();
    _disabledInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppPlainTextFormRow(
        label: '默认状态',
        controller: _inputController,
        hintText: '请输入内容',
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
    ],
  );
}
