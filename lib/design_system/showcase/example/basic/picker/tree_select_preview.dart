import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/tree_select/app_tree_select.dart';

import 'tree_select_fixtures.dart';

class TreeSelectPreview extends StatefulWidget {
  const TreeSelectPreview({super.key});

  @override
  State<TreeSelectPreview> createState() => _TreeSelectPreviewState();
}

class _TreeSelectPreviewState extends State<TreeSelectPreview> {
  Object? _selectedKey;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SizedBox(
        height: AppSpacing.space48 * 6,
        child: AppTreeSelect<String>(
          nodes: sampleTreeNodes,
          selectedKey: _selectedKey,
          initialExpandedKeys: const {'documents'},
          isSelectable: (node) => node.children.isEmpty,
          isEnabled: (node) => node.key != 'personal',
          leadingBuilder: (_, node) => Icon(
            node.children.isEmpty
                ? Icons.insert_drive_file_outlined
                : Icons.folder_outlined,
          ),
          onSelected: (node) => setState(() => _selectedKey = node.key),
        ),
      ),
      Text('当前选中：${_selectedKey ?? '未选择'}'),
    ],
  );
}
