import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';

class StepperPreview extends StatefulWidget {
  const StepperPreview({super.key});

  @override
  State<StepperPreview> createState() => _StepperPreviewState();
}

class _StepperPreviewState extends State<StepperPreview> {
  var _retries = 0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SfListItem(
        title: '重试次数',
        description: '0 到 5 次，长按连续调整',
        trailing: SfStepper(
          semanticLabel: '重试次数',
          size: SfStepperSize.small,
          value: _retries,
          min: 0,
          max: 5,
          onChanged: (value) => setState(() => _retries = value),
        ),
      ),
      const SfListItem(
        title: '保留天数',
        description: '已禁用',
        trailing: SfStepper(semanticLabel: '保留天数', value: 30, onChanged: null),
      ),
    ],
  );
}
