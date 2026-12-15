import 'package:flutter/material.dart';

import 'package:smartflow/design_system/widget/feedback/app_status_badge.dart';
import 'package:smartflow/design_system/widget/feedback/app_status_banner.dart';
import 'package:smartflow/design_system/widget/display/app_supporting_items.dart';

class SupportingItemsPreview extends StatelessWidget {
  const SupportingItemsPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppSupportingItems(
      items: [
        AppSupportingText('到期 07-25'),
        AppSupportingText('2 个阶段'),
        AppSupportingText('2 条逾期', tone: AppStatusTone.danger),
      ],
    );
  }
}
