import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class SectionCardPreview extends StatelessWidget {
  const SectionCardPreview({super.key});
  @override
  Widget build(BuildContext context) => const AppSectionCard(
    title: '分组标题',
    subtitle: '辅助说明',
    child: Text('内容由使用方组合'),
  );
}
