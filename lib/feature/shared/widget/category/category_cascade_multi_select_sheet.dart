import 'package:flutter/material.dart';

import 'package:smartflow/application/ledger/ledger_query_api.dart';
import 'package:smartflow/design_system/design_system.dart';

Future<Set<String>?> showCategoryCascadeMultiSelectSheet({
  required BuildContext context,
  required List<CategoryNode> expenseTree,
  required List<CategoryNode> incomeTree,
  required Set<String> selectedIds,
}) {
  return showSfMultiCascaderSheet<String>(
    context: context,
    title: '选择分类',
    options: [
      SfPickerOption<String>(
        value: null,
        label: '支出',
        children: [for (final node in expenseTree) _categoryNode(node)],
      ),
      SfPickerOption<String>(
        value: null,
        label: '收入',
        children: [for (final node in incomeTree) _categoryNode(node)],
      ),
    ],
    selectedValues: selectedIds,
  );
}

SfPickerOption<String> _categoryNode(CategoryNode node) {
  return SfPickerOption(
    value: node.account.id,
    label: node.account.name,
    children: [
      for (final child in node.children)
        SfPickerOption(value: child.id, label: child.name),
    ],
  );
}
