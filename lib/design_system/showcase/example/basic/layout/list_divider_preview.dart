import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/layout/app_list_divider.dart';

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
