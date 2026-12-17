import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class CheckboxPreview extends StatefulWidget {
  const CheckboxPreview({super.key});
  @override
  State<CheckboxPreview> createState() => _CheckboxPreviewState();
}

class _CheckboxPreviewState extends State<CheckboxPreview> {
  var _checked = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      Checkbox(
        value: _checked,
        onChanged: (value) => setState(() => _checked = value ?? false),
      ),
      ShowcaseState(
        label: '禁用',
        child: const Checkbox(value: true, onChanged: null),
      ),
    ],
  );
}
