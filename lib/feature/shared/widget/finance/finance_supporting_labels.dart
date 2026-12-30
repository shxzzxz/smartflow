import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

class FinanceSupportingLabels extends StatelessWidget {
  const FinanceSupportingLabels({required this.items, super.key});

  final List<SfLabelData> items;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.space8,
    runSpacing: AppSpacing.space2,
    children: [
      for (final item in items)
        SfLabel.fromData(
          data: item,
          size: SfLabelSize.small,
          variant: SfLabelVariant.plain,
          style: SfLabelStyle(labelStyle: context.appTextStyles.listSupporting),
        ),
    ],
  );
}
