import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class SwitchPreview extends StatefulWidget {
  const SwitchPreview({super.key});
  @override
  State<SwitchPreview> createState() => _SwitchPreviewState();
}

class _SwitchPreviewState extends State<SwitchPreview> {
  var _checked = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      AppSwitch(
        value: _checked,
        onChanged: (value) => setState(() => _checked = value),
      ),
      ShowcaseState(
        label: '禁用',
        child: const AppSwitch(value: true, onChanged: null),
      ),
    ],
  );
}
