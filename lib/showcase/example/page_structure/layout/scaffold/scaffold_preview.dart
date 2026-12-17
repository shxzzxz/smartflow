import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/component.dart';

class ScaffoldPreview extends StatelessWidget {
  const ScaffoldPreview({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: AppComponentTokens.pageBackgroundPreviewHeight,
    child: AppScaffold(
      body: Column(
        children: [
          AppPageHeader(title: '示例页面', showBackButton: false),
          Expanded(child: Center(child: Text('页面内容'))),
        ],
      ),
    ),
  );
}
