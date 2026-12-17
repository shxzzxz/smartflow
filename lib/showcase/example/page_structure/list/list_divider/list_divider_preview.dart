import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

class ListDividerPreview extends StatelessWidget {
  const ListDividerPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [Text('列表内容一'), AppListDivider(), Text('列表内容二')],
    );
  }
}
