import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';

class RadioPreview extends StatefulWidget {
  const RadioPreview({super.key});
  @override
  State<RadioPreview> createState() => _RadioPreviewState();
}

class _RadioPreviewState extends State<RadioPreview> {
  String? _selected = '按月';
  @override
  Widget build(BuildContext context) => RadioGroup<String>(
    groupValue: _selected,
    onChanged: (value) => setState(() => _selected = value),
    child: Column(
      children: [
        for (final item in ['按月', '按季', '按年'])
          MergeSemantics(
            child: ListTile(
              title: Text(item),
              enabled: item != '按季',
              onTap: item == '按季'
                  ? null
                  : () => setState(() => _selected = item),
              trailing: SfRadio(
                value: item,
                enabled: item != '按季',
                style: const SfRadioStyle(variant: SfRadioVariant.checkmark),
              ),
            ),
          ),
      ],
    ),
  );
}
