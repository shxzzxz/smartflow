import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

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
  var _multiple = false;
  var _selectionBehavior = SfTreeSelectSelectionBehavior.independent;
  Object? _selectedKey;
  Set<Object> _selectedKeys = const {};

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: AppSpacing.space48 * 5, child: _tree()),
        Text(_selectionLabel),
      ],
    ),
    controls: [
      ShowcaseToggle(
        label: '多选',
        property: 'mode',
        value: _multiple,
        onChanged: (value) => setState(() => _multiple = value),
      ),
      if (_multiple)
        ShowcaseChoice<SfTreeSelectSelectionBehavior>(
          label: '父子选择',
          property: 'selectionBehavior',
          value: _selectionBehavior,
          options: const {
            SfTreeSelectSelectionBehavior.independent: '独立',
            SfTreeSelectSelectionBehavior.linked: '联动',
          },
          onChanged: (value) => setState(() => _selectionBehavior = value),
        ),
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

  Widget _tree() {
    final leadingBuilder = _showIcons
        ? (BuildContext context, SfTreeNode<String> node) => Icon(
            node.children.isEmpty
                ? Icons.insert_drive_file_outlined
                : Icons.folder_outlined,
          )
        : null;
    if (_multiple) {
      return SfTreeSelect<String>.multiple(
        nodes: sampleTreeNodes,
        selectedKeys: _selectedKeys,
        selectionBehavior: _selectionBehavior,
        isSelectable: (node) => !_leafOnly || node.children.isEmpty,
        isEnabled: (node) => !_disableBranch || node.key != 'documents',
        leadingBuilder: leadingBuilder,
        onChanged: (keys) => setState(() => _selectedKeys = keys),
      );
    }
    return SfTreeSelect<String>.single(
      nodes: sampleTreeNodes,
      selectedKey: _selectedKey,
      isSelectable: (node) => !_leafOnly || node.children.isEmpty,
      isEnabled: (node) => !_disableBranch || node.key != 'documents',
      leadingBuilder: leadingBuilder,
      onSelected: (node) => setState(() => _selectedKey = node.key),
    );
  }

  String get _selectionLabel => _multiple
      ? '当前选中：${_selectedKeys.isEmpty ? '未选择' : _selectedKeys.join('、')}'
      : '当前选中：${_selectedKey ?? '未选择'}';
}
