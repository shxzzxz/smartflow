import 'package:flutter/material.dart';
import 'package:smartflow/feature/insurance/widget/insurance/insurance_coverage_overview_card.dart';

import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class InsuranceCoveragePreview extends StatelessWidget {
  const InsuranceCoveragePreview({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        PreviewBackdrop(
          child: InsuranceCoverageOverviewCard(
            title: '保障责任',
            summary: '覆盖住院、门诊等医疗费用。',
            highlights: '涵盖多种医疗费用\n可记录续保条件\n保障规则集中查看',
            waitingPeriodDescription: '30天',
            exclusionsDescription: '既往症约定、免责及除外事项以记录的合同约定为准。',
            showResponsibilitiesLink: true,
            onTap: () => showcaseMessage(context, '查看全部保障责任'),
          ),
        ),
        ShowcaseState(
          label: '未录入保障说明',
          child: PreviewBackdrop(
            child: InsuranceCoverageOverviewCard(
              title: '保障责任',
              summary: null,
              highlights: null,
              showResponsibilitiesLink: true,
              onTap: () => showcaseMessage(context, '录入保障责任'),
            ),
          ),
        ),
      ],
    );
  }
}
