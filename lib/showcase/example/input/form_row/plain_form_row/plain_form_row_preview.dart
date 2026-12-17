import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainFormRowPreview extends StatelessWidget {
  const PlainFormRowPreview({super.key});

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      AppPlainFormRow(
        label: '自定义内容',
        supportingText: '基础行只负责标签、状态和内容布局',
        child: const Text('组件内容'),
      ),
    ],
  );
}
