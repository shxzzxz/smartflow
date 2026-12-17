import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class SliderPreview extends StatefulWidget {
  const SliderPreview({super.key});
  @override
  State<SliderPreview> createState() => _SliderPreviewState();
}

class _SliderPreviewState extends State<SliderPreview> {
  var _value = 0.5;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      Slider(
        value: _value,
        onChanged: (value) => setState(() => _value = value),
      ),
      ShowcaseState(
        label: '禁用',
        child: const Slider(value: 0.5, onChanged: null),
      ),
    ],
  );
}
