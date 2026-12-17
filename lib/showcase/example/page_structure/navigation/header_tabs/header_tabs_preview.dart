import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';

import '../header_stage.dart';

class HeaderTabsPreview extends StatelessWidget {
  const HeaderTabsPreview({super.key});

  @override
  Widget build(BuildContext context) => headerExample(
    context,
    '居中页签',
    DefaultTabController(
      length: 2,
      child: AppPageHeader.custom(
        showBackButton: false,
        titleContent: const AppHeaderTabs(labels: ['概览', '明细']),
      ),
    ),
  );
}
