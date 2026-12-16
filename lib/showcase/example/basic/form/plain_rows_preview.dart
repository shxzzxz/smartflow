import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/form/app_plain_form_row.dart';

class PlainRowsPreview extends StatelessWidget {
  const PlainRowsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPlainFormSection(
      children: [
        AppPlainFormRow(
          label: '自定义内容',
          supportingText: '基础行只负责标签、状态和内容布局',
          child: const Text('组件内容'),
        ),
        const AppPlainValueRow(label: '只读值', value: '示例值'),
        const AppPlainValueRow(
          label: '左对齐值',
          value: '可选内容',
          valueAlignment: AppPlainRowValueAlignment.start,
        ),
      ],
    );
  }
}
