import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainValueRowPreview extends StatelessWidget {
  const PlainValueRowPreview({super.key});

  @override
  Widget build(BuildContext context) => AppPlainFormSection(
    children: [
      const AppPlainValueRow(label: '只读值', value: '示例值'),
      const AppPlainValueRow(
        label: '左对齐值',
        value: '可选内容',
        valueAlignment: AppPlainRowValueAlignment.start,
      ),
    ],
  );
}
