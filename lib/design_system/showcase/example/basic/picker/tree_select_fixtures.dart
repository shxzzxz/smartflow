import 'package:smartflow/design_system/widget/picker/tree_select/tree_node.dart';

const sampleTreeNodes = <TreeNode<String>>[
  TreeNode(
    key: 'documents',
    label: '文档',
    data: 'documents',
    children: [
      TreeNode(
        key: 'work',
        label: '工作',
        data: 'work',
        children: [TreeNode(key: 'report', label: '报告', data: 'report')],
      ),
      TreeNode(key: 'personal', label: '个人', data: 'personal'),
    ],
  ),
  TreeNode(key: 'archive', label: '归档', data: 'archive'),
];
