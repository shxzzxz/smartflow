import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class PlainFormSectionPreview extends StatelessWidget {
  const PlainFormSectionPreview({super.key});

  @override
  Widget build(BuildContext context) => const AppPlainFormSection(
    children: [
      AppPlainValueRow(label: '名称', value: '日常'),
      AppPlainValueRow(label: '状态', value: '可用'),
    ],
  );
}
