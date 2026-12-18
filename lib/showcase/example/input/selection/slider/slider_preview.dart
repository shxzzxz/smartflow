import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';

class SliderPreview extends StatefulWidget {
  const SliderPreview({super.key});
  @override
  State<SliderPreview> createState() => _SliderPreviewState();
}

class _SliderPreviewState extends State<SliderPreview> {
  double _value = .5;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text('背景不透明度  ${(_value * 100).round()}%'),
      SfSlider(
        value: _value,
        keyPoints: const [.25, .5, .75],
        onChanged: (value) => setState(() => _value = value),
      ),
      const Text('细轨 · 禁用'),
      const SfSlider(
        value: .6,
        divisions: 5,
        style: SfSliderStyle(variant: SfSliderVariant.slim),
        onChanged: null,
      ),
    ],
  );
}
