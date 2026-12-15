import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/widget/business/category/category_grid_picker.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/object_picker/category_fixtures.dart';

class CategoryGridPickerPreview extends StatefulWidget {
  const CategoryGridPickerPreview({super.key});
  @override
  State<CategoryGridPickerPreview> createState() =>
      _CategoryGridPickerPreviewState();
}

class _CategoryGridPickerPreviewState extends State<CategoryGridPickerPreview> {
  late final List<CategoryNode> _sampleCategoryNodes = [
    CategoryNode(
      account: sampleCategory('cat-dining', '餐饮', 'meal'),
      children: [
        sampleCategory('cat-breakfast', '早餐', 'cup-line'),
        sampleCategory('cat-lunch', '午餐', 'bowl-line'),
      ],
    ),
    CategoryNode(account: sampleCategory('cat-transport', '交通', 'metro')),
    CategoryNode(account: sampleCategory('cat-shopping', '购物', 'shopping')),
  ];
  String? _selectedCategoryRootId = 'cat-dining';
  String? _selectedCategoryId = 'cat-breakfast';

  @override
  Widget build(BuildContext context) => _categoryGridPickerPreview();

  Widget _categoryGridPickerPreview() {
    return CategoryGridPicker(
      nodes: _sampleCategoryNodes,
      selectedRootId: _selectedCategoryRootId,
      selectedCategoryId: _selectedCategoryId,
      emptyLabel: '暂无分类',
      onRootSelected: (root) => setState(() {
        _selectedCategoryRootId = root.id;
        _selectedCategoryId = root.id;
      }),
      onChildSelected: (root, child) => setState(() {
        _selectedCategoryRootId = root.id;
        _selectedCategoryId = child.id;
      }),
      onAddRoot: () => showcaseMessage(context, '新增一级分类'),
      onAddChild: (_) => showcaseMessage(context, '新增子分类'),
    );
  }
}
