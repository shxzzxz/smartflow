import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/icon_choice_grid.dart';

class IconChoiceGridPreview extends StatefulWidget {
  const IconChoiceGridPreview({super.key});
  @override
  State<IconChoiceGridPreview> createState() => _IconChoiceGridPreviewState();
}

class _IconChoiceGridPreviewState extends State<IconChoiceGridPreview> {
  String? _selectedIconKey = 'meal';

  @override
  Widget build(BuildContext context) => _iconChoiceGridPreview();

  Widget _iconChoiceGridPreview() {
    final specs = BusinessIconScope.of(
      context,
    ).search(usage: BusinessIconUsage.expenseCategory).take(10);
    return IconChoiceGrid(
      choices: [
        for (final spec in specs)
          IconChoiceGridItem(
            iconKey: spec.ref.id,
            label: spec.label,
            iconBuilder: (context, size) =>
                BusinessIcon(iconRef: spec.ref.id, size: size),
          ),
      ],
      selectedKey: _selectedIconKey,
      onChanged: (value) => setState(() => _selectedIconKey = value),
      maxVisibleRows: 2,
      tileMainExtent: 132,
    );
  }
}
