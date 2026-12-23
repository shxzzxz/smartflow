import 'package:smartflow/design_system/design_system.dart';

const sampleTreeNodes = <SfTreeNode<String>>[
  SfTreeNode(
    key: 'documents',
    label: '文档',
    data: 'documents',
    children: [
      SfTreeNode(
        key: 'work',
        label: '工作',
        data: 'work',
        children: [SfTreeNode(key: 'report', label: '报告', data: 'report')],
      ),
      SfTreeNode(key: 'personal', label: '个人', data: 'personal'),
    ],
  ),
  SfTreeNode(key: 'archive', label: '归档', data: 'archive'),
];
