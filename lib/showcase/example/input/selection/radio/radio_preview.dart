import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class RadioPreview extends StatefulWidget {
  const RadioPreview({super.key});
  @override
  State<RadioPreview> createState() => _RadioPreviewState();
}

class _RadioPreviewState extends State<RadioPreview> {
  var _selected = 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      RadioGroup<int>(
        groupValue: _selected,
        onChanged: (value) => setState(() => _selected = value ?? 0),
        child: const Wrap(
          children: [Radio<int>(value: 0), Radio<int>(value: 1)],
        ),
      ),
      ShowcaseState(
        label: '禁用',
        child: RadioGroup<int>(
          groupValue: 0,
          onChanged: (_) {},
          child: const Wrap(
            children: [
              Radio<int>(value: 0, enabled: false),
              Radio<int>(value: 1, enabled: false),
            ],
          ),
        ),
      ),
    ],
  );
}
