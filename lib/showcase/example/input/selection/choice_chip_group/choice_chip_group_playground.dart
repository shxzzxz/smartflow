import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class ChoiceChipPlayground extends StatefulWidget {
  const ChoiceChipPlayground({super.key});

  @override
  State<ChoiceChipPlayground> createState() => _ChoiceChipPlaygroundState();
}

class _ChoiceChipPlaygroundState extends State<ChoiceChipPlayground> {
  static const _labels = {0: '纯色', 1: '单色光晕', 2: '多色光晕'};
  var _size = AppChoiceChipSize.regular;
  var _layout = AppChoiceChipLayout.wrap;
  var _selected = 0;
  var _enabled = true;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: AppChoiceChipGroup<int>(
      key: const ValueKey('playground-chips'),
      options: [
        for (final entry in _labels.entries)
          AppChoiceChipOption(value: entry.key, label: entry.value),
      ],
      size: _size,
      layout: _layout,
      selected: _selected,
      enabled: _enabled,
      onChanged: (value) => setState(() => _selected = value),
    ),
    controls: [
      ShowcaseChoice<AppChoiceChipSize>(
        label: '尺寸',
        property: 'size',
        value: _size,
        options: {for (final size in AppChoiceChipSize.values) size: size.name},
        onChanged: (value) => setState(() => _size = value),
      ),
      ShowcaseChoice<AppChoiceChipLayout>(
        controlKey: const ValueKey('playground-chip-layout'),
        label: '布局',
        property: 'layout',
        value: _layout,
        options: {
          for (final layout in AppChoiceChipLayout.values) layout: layout.name,
        },
        onChanged: (value) => setState(() => _layout = value),
      ),
      ShowcaseChoice<int>(
        label: '选中值',
        property: 'selected',
        value: _selected,
        options: _labels,
        onChanged: (value) => setState(() => _selected = value),
      ),
      ShowcaseToggle(
        label: '可用',
        property: 'enabled',
        value: _enabled,
        onChanged: (value) => setState(() => _enabled = value),
      ),
    ],
  );
}
