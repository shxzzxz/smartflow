import 'package:flutter/material.dart';
import 'package:smartflow/widget/business/transaction/transaction_progress_badges.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/showcase/example/business/transaction/transaction_fixtures.dart';

class TransactionProgressBadgesPreview extends StatelessWidget {
  const TransactionProgressBadgesPreview({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space12,
      children: [
        ShowcaseState(
          inline: true,
          label: '宽度充足显示全部徽章',
          child: PreviewBox(
            child: TransactionProgressBadges(badges: sampleTransactionBadges),
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '宽度不足聚合为 +N',
          child: PreviewBox(
            width: 132,
            child: TransactionProgressBadges(badges: sampleTransactionBadges),
          ),
        ),
      ],
    );
  }
}
