import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainIntegerFormRowPreview extends StatefulWidget {
  const PlainIntegerFormRowPreview({super.key});

  @override
  State<PlainIntegerFormRowPreview> createState() =>
      _PlainIntegerFormRowPreviewState();
}

class _PlainIntegerFormRowPreviewState
    extends State<PlainIntegerFormRowPreview> {
  final _integerController = TextEditingController(text: '12');

  @override
  void dispose() {
    _integerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppPlainIntegerFormRow(
        label: '数量',
        controller: _integerController,
        hintText: '请输入整数',
      ),
    ],
  );
}
