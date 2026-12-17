import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class PlainTextAreaFormRowPreview extends StatefulWidget {
  const PlainTextAreaFormRowPreview({super.key});

  @override
  State<PlainTextAreaFormRowPreview> createState() =>
      _PlainTextAreaFormRowPreviewState();
}

class _PlainTextAreaFormRowPreviewState
    extends State<PlainTextAreaFormRowPreview> {
  final _paragraphController = TextEditingController();
  final _limitedParagraphController = TextEditingController();

  @override
  void dispose() {
    _paragraphController.dispose();
    _limitedParagraphController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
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
