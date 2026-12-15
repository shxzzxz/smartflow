import 'package:flutter/material.dart';
import 'package:smartflow/widget/business/account/account_endpoint.dart';
import 'package:smartflow/widget/business/account/account_endpoint_view.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/spacing.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';

class AccountEndpointPreview extends StatelessWidget {
  const AccountEndpointPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final style = context.appTextStyles.transactionSupporting;
    const endpoint = AccountEndpoint(label: '现金账户', iconKey: 'cash');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.space12,
      children: [
        ShowcaseState(
          inline: true,
          label: '默认（尾随排布）',
          child: PreviewBox(
            width: 176,
            child: AccountEndpointView(endpoint: endpoint, style: style),
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '紧凑前置',
          child: PreviewBox(
            width: 176,
            child: AccountEndpointView.compactLeading(
              endpoint: endpoint,
              style: style,
            ),
          ),
        ),
        ShowcaseState(
          inline: true,
          label: '紧凑尾随',
          child: PreviewBox(
            width: 176,
            child: AccountEndpointView.compactTrailing(
              endpoint: endpoint,
              style: style,
            ),
          ),
        ),
      ],
    );
  }
}
