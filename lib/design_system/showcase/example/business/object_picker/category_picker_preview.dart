import 'package:flutter/material.dart';
import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/widget/business/category/category_picker_sheet.dart';

import 'package:smartflow/design_system/showcase/example/business/object_picker/category_fixtures.dart';

class CategoryPickerPreview extends StatefulWidget {
  const CategoryPickerPreview({super.key});
  @override
  State<CategoryPickerPreview> createState() => _CategoryPickerPreviewState();
}

class _CategoryPickerPreviewState extends State<CategoryPickerPreview> {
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
  String? _selectedPickerCategoryId = 'cat-lunch';

  @override
  Widget build(BuildContext context) => _categoryPickerPreview();

  Widget _categoryPickerPreview() {
    final sections = [
      CategoryPickerSection(
        type: AccountType.expense,
        label: '支出',
        nodes: [
          for (final node in _sampleCategoryNodes)
            CategoryPickerNode(
              id: node.account.id,
              label: node.account.name,
              iconKey: node.account.iconKey,
              children: [
                for (final child in node.children)
                  CategoryPickerNode(
                    id: child.id,
                    label: child.name,
                    iconKey: child.iconKey,
                  ),
              ],
            ),
        ],
      ),
      const CategoryPickerSection(
        type: AccountType.income,
        label: '收入',
        nodes: [
          CategoryPickerNode(
            id: 'cat-salary',
            label: '工资',
            children: [
              CategoryPickerNode(id: 'cat-salary-base', label: '基本工资'),
            ],
          ),
        ],
      ),
    ];
    return SizedBox(
      height: 380,
      child: CategoryPickerSheet(
        sections: sections,
        selectableIds: {
          for (final section in sections)
            for (final root in section.nodes) ...[
              root.id,
              for (final child in root.children) child.id,
            ],
        },
        selectedId: _selectedPickerCategoryId,
        onCategoryTap: (categoryId) =>
            setState(() => _selectedPickerCategoryId = categoryId),
      ),
    );
  }
}
