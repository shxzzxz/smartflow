import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/feature/shared/widget/counterparty/counterparty_badge.dart';
import 'package:smartflow/feature/shared/widget/tag/tag_badge.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

class TransactionBadgesPreview extends StatelessWidget {
  const TransactionBadgesPreview({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.space12,
    children: [
      ShowcaseState(
        inline: true,
        label: '标签',
        child: TagBadge(name: '旅行'),
      ),
      ShowcaseState(
        inline: true,
        label: '对手方',
        child: CounterpartyBadge(name: '城市公共交通服务中心机场快线营业部'),
      ),
    ],
  );
}
