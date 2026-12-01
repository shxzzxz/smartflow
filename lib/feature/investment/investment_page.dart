import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:remixicon/remixicon.dart';

import '../../design_system/token/spacing.dart';
import '../../design_system/widget/app_empty_state.dart';
import '../../design_system/widget/app_list_section.dart';
import '../../design_system/widget/app_page_header.dart';
import '../../design_system/widget/app_scaffold.dart';
import '../../design_system/widget/app_section_header.dart';
import '../../design_system/widget/app_status_banner.dart';
import 'holding_detail_page.dart';
import 'investment_holdings_list.dart';
import 'investment_view_model.dart';

class InvestmentPage extends ConsumerWidget {
  const InvestmentPage({required this.accountId, super.key});
  final String accountId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(investmentAccountProvider(accountId));
    final scope = (account: accountId, holding: null as HoldingKey?);
    final pricing = ref.watch(pricingProvider(scope));
    final valuation = pricing.value;
    return AppScaffold(
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '投资持仓',
              actions: [
                AppHeaderIconButton(
                  icon: RemixIcons.refresh_line,
                  tooltip: '刷新报价',
                  onPressed: state.asData == null || pricing.refreshing
                      ? null
                      : ref.read(pricingProvider(scope).notifier).refresh,
                ),
              ],
            ),
            if (pricing.refreshing) const LinearProgressIndicator(),
            Expanded(
              child: state.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) =>
                    const Center(child: AppEmptyState(title: '投资账户加载失败')),
                data: (data) {
                  if (valuation == null) {
                    return pricing.failed
                        ? const Center(
                            child: AppEmptyState(title: '估值加载失败，请刷新重试'),
                          )
                        : const Center(child: CircularProgressIndicator());
                  }
                  final historical = historicalHoldingKeys(data);
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.space12,
                      AppSpacing.space8,
                      AppSpacing.space12,
                      AppSpacing.space20,
                    ),
                    children: [
                      if (pricing.failed) ...[
                        const AppStatusBanner(
                          message: '部分报价未更新，请以标注的报价时间为准',
                          tone: AppStatusBannerTone.warning,
                        ),
                        const SizedBox(height: AppSpacing.space12),
                      ],
                      InvestmentHoldingsList(
                        account: accountId,
                        rows: valuation.rows,
                        header: const AppSectionHeader(title: '持仓'),
                      ),
                      if (historical.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.space20),
                        AppListSection(
                          header: const AppSectionHeader(title: '历史持仓'),
                          children: [
                            for (final key in historical)
                              ListTile(
                                title: Text(data.products[key.product]!.name),
                                subtitle: Text(
                                  '${key.venue.label} ${data.products[key.product]!.code}'
                                      .trimRight(),
                                ),
                                trailing: const Icon(
                                  RemixIcons.arrow_right_s_line,
                                ),
                                onTap: () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) => HoldingDetailPage(
                                      account: accountId,
                                      holding: key,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
