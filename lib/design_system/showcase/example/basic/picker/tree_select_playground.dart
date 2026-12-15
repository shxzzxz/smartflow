import 'package:flutter/material.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/picker/tree_select/app_tree_select.dart';

import 'tree_select_fixtures.dart';

class TreeSelectPlayground extends StatefulWidget {
  const TreeSelectPlayground({super.key});

  @override
  State<TreeSelectPlayground> createState() => _TreeSelectPlaygroundState();
}

class _TreeSelectPlaygroundState extends State<TreeSelectPlayground> {
  var _leafOnly = false;
  var _disableBranch = false;
  var _showIcons = true;
  var _revision = 0;
  Object? _selectedKey;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _leafOnly = false;
      _disableBranch = false;
      _showIcons = true;
      _selectedKey = null;
      _revision++;
    }),
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: AppSpacing.space48 * 5,
          child: AppTreeSelect<String>(
            key: ValueKey(_revision),
            nodes: sampleTreeNodes,
            selectedKey: _selectedKey,
            isSelectable: (node) => !_leafOnly || node.children.isEmpty,
            isEnabled: (node) => !_disableBranch || node.key != 'documents',
            leadingBuilder: _showIcons
                ? (_, node) => Icon(
                    node.children.isEmpty
                        ? Icons.insert_drive_file_outlined
                        : Icons.folder_outlined,
                  )
                : null,
            onSelected: (node) => setState(() => _selectedKey = node.key),
          ),
        ),
        Text('当前选中：${_selectedKey ?? '未选择'}'),
      ],
    ),
    controls: [
      ShowcaseToggle(
        label: '仅叶节点可选',
        property: 'isSelectable',
        value: _leafOnly,
        onChanged: (value) => setState(() => _leafOnly = value),
      ),
      ShowcaseToggle(
        label: '禁用父节点选择',
        property: 'isEnabled',
        value: _disableBranch,
        onChanged: (value) => setState(() => _disableBranch = value),
      ),
      ShowcaseToggle(
        label: '显示图标',
        property: 'leadingBuilder',
        value: _showIcons,
        onChanged: (value) => setState(() => _showIcons = value),
      ),
    ],
  );
}
