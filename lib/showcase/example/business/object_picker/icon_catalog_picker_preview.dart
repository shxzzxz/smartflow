import 'package:flutter/material.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon.dart';
import 'package:smartflow/feature/shared/widget/icon/icon_catalog_picker.dart';

class IconCatalogPickerPreview extends StatefulWidget {
  const IconCatalogPickerPreview({super.key});
  @override
  State<IconCatalogPickerPreview> createState() =>
      _IconCatalogPickerPreviewState();
}

class _IconCatalogPickerPreviewState extends State<IconCatalogPickerPreview> {
  String? _selectedIconKey = 'meal';

  @override
  Widget build(BuildContext context) => _iconCatalogPickerPreview();

  Widget _iconCatalogPickerPreview() {
    return IconCatalogPicker(
      usage: BusinessIconUsage.expenseCategory,
      selectedRef: _selectedIconKey,
      onChanged: (value) => setState(() => _selectedIconKey = value),
    );
  }
}
