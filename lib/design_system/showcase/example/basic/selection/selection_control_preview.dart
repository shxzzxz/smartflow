import 'package:flutter/material.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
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
        'choiceChips' => AppChoiceChipGroup<int>(
          options: const [
            AppChoiceChipOption(value: 0, label: '选项一'),
            AppChoiceChipOption(value: 1, label: '选项二'),
          ],
          selected: _selected,
          onChanged: (value) => setState(() => _selected = value),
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
          'switch' => const AppSwitch(value: false, onChanged: null),
          'choiceChips' => AppChoiceChipGroup<int>(
            options: const [
              AppChoiceChipOption(value: 0, label: '选项一'),
              AppChoiceChipOption(value: 1, label: '选项二'),
            ],
            selected: 0,
            onChanged: null,
          ),
          'checkbox' => const Checkbox(value: false, onChanged: null),
          'radio' => const Radio<int>(value: 0, enabled: false),
          'slider' => const Slider(value: 0.5, onChanged: null),
          _ => const SizedBox.shrink(),
        },
      ),
    ],
  );
}
