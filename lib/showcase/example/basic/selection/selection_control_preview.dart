import 'package:flutter/material.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/selection/app_choice_chip_group.dart';
import 'package:smartflow/design_system/widget/selection/app_switch.dart';

/// Each catalog entry selects one control family and owns its local state.
class SelectionControlPreview extends StatefulWidget {
  const SelectionControlPreview({required this.kind, super.key});

  final String kind;

  @override
  State<SelectionControlPreview> createState() =>
      _SelectionControlPreviewState();
}

class _SelectionControlPreviewState extends State<SelectionControlPreview> {
  var _checked = false;
  var _selected = 0;
  int? _filter;
  var _value = 0.5;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space16,
    children: [
      switch (widget.kind) {
        'switch' => AppSwitch(
          value: _checked,
          onChanged: (value) => setState(() => _checked = value),
        ),
        'choiceChips' => AppChoiceChipGroup<int?>(
          size: AppChoiceChipSize.compact,
          options: const [
            AppChoiceChipOption(value: null, label: '全部'),
            AppChoiceChipOption(value: 0, label: '医疗险'),
            AppChoiceChipOption(value: 1, label: '意外险'),
            AppChoiceChipOption(value: 2, label: '重疾险'),
            AppChoiceChipOption(value: 3, label: '寿险'),
          ],
          selected: _filter,
          onChanged: (value) => setState(() => _filter = value),
        ),
        'checkbox' => Checkbox(
          value: _checked,
          onChanged: (value) => setState(() => _checked = value ?? false),
        ),
        'radio' => RadioGroup<int>(
          groupValue: _selected,
          onChanged: (value) => setState(() => _selected = value ?? 0),
          child: const Wrap(
            children: [Radio<int>(value: 0), Radio<int>(value: 1)],
          ),
        ),
        'slider' => Slider(
          value: _value,
          onChanged: (value) => setState(() => _value = value),
        ),
        _ => throw ArgumentError.value(widget.kind, 'kind'),
      },
      ShowcaseState(
        label: '禁用',
        child: switch (widget.kind) {
          'switch' => const AppSwitch(value: true, onChanged: null),
          'choiceChips' => AppChoiceChipGroup<int>(
            layout: AppChoiceChipLayout.equalWidth,
            options: const [
              AppChoiceChipOption(value: 0, label: '经典'),
              AppChoiceChipOption(value: 1, label: '玻璃'),
            ],
            selected: 0,
            onChanged: null,
          ),
          'checkbox' => const Checkbox(value: true, onChanged: null),
          'radio' => RadioGroup<int>(
            groupValue: 0,
            onChanged: (_) {},
            child: const Wrap(
              children: [
                Radio<int>(value: 0, enabled: false),
                Radio<int>(value: 1, enabled: false),
              ],
            ),
          ),
          'slider' => const Slider(value: 0.5, onChanged: null),
          _ => const SizedBox.shrink(),
        },
      ),
    ],
  );
}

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
    onReset: () => setState(() {
      _size = AppChoiceChipSize.regular;
      _layout = AppChoiceChipLayout.wrap;
      _selected = 0;
      _enabled = true;
    }),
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
