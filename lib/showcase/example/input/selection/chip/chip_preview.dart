import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';

class ChipPreview extends StatefulWidget {
  const ChipPreview({super.key});
  @override
  State<ChipPreview> createState() => _ChipPreviewState();
}

class _ChipPreviewState extends State<ChipPreview> {
  final _labels = {'本月', '日常账本', '餐饮'};
  final _filters = <String>{'本月'};
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final item in _labels)
        SfChip(
          key: ValueKey(item),
          label: item,
          selected: _filters.contains(item),
          onSelected: (checked) => setState(() {
            if (checked) {
              _filters.add(item);
            } else {
              _filters.remove(item);
            }
          }),
          onRemoved: () => setState(() {
            _labels.remove(item);
            _filters.remove(item);
          }),
        ),
      SfChip.action(
        label: '恢复',
        leading: const Icon(Icons.refresh_rounded),
        style: const SfChipStyle(preset: SfChipPreset.outlined),
        onPressed: _labels.length == 3
            ? null
            : () => setState(() => _labels.addAll(['本月', '日常账本', '餐饮'])),
      ),
    ],
  );
}
