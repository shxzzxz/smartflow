import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class SectionHeaderPreview extends StatelessWidget {
  const SectionHeaderPreview({super.key});

  @override
  Widget build(BuildContext context) => const AppSectionHeader(
    title: '界面设置',
    subtitle: '控制应用的基础显示行为',
    trailing: Text('2 项'),
  );
}
