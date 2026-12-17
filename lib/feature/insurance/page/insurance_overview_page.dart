import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:remixicon/remixicon.dart';

import '../../../design_system/token/component.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/widget/feedback/app_empty_state.dart';
import 'package:smartflow/design_system/widget/navigation/app_page_header.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import '../presentation/insurance_presentation.dart';
import '../view_model/insurance_overview_view_model.dart';
import '../widget/insurance/insurance_metric_strip.dart';
import '../widget/insurance/insurance_overview_hero.dart';
import '../widget/member/insurance_member_strip.dart';
import 'package:smartflow/design_system/widget/layout/app_scaffold.dart';

class InsuranceOverviewPage extends ConsumerWidget {
  const InsuranceOverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(insuranceOverviewViewModelProvider);
    final value = overview.asData?.value;
    final hasMembers = value?.overview.members.isNotEmpty ?? false;
    return AppScaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: '保险',
              actions: [
                AppHeaderIconButton(
                  icon: RemixIcons.user_heart_line,
                  tooltip: '成员管理',
                  onPressed: () => context.push('/insurance/members'),
                ),
                AppHeaderIconButton(
                  icon: RemixIcons.shield_check_line,
                  tooltip: '保单管理',
                  onPressed: () => context.push('/insurance/policies'),
                ),
              ],
            ),
            Expanded(
              child: overview.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) => Center(
                  child: SfButton(
                    onPressed: () =>
                        ref.invalidate(insuranceOverviewViewModelProvider),
                    label: '加载失败，点击重试',
                    style: const SfButtonStyle.borderless(),
                  ),
                ),
                data: (state) => ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.space16,
                    AppSpacing.space8,
                    AppSpacing.space16,
                    AppSpacing.space24,
                  ),
                  children: [
                    const InsuranceOverviewHero(),
                    const SizedBox(height: AppSpacing.space20),
                    const AppSectionHeader(title: '家庭保障概况'),
                    const SizedBox(height: AppSpacing.space8),
                    AppSurface(
                      variant: AppSurfaceVariant.filled,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.space8,
                          vertical: AppSpacing.space8,
                        ),
                        child: InsuranceMetricStrip(
                          metrics: [
                            InsuranceMetric(
                              icon: RemixIcons.shield_check_fill,
                              label: '保单数量',
                              value: '${state.overview.activePolicyCount}',
                            ),
                            InsuranceMetric(
                              icon: RemixIcons.team_fill,
                              label: '保障成员',
                              value: '${state.overview.coveredMemberCount}',
                              unit: '人',
                            ),
                            InsuranceMetric(
                              icon: RemixIcons.calendar_fill,
                              label: '年度保费',
                              value: insuranceDisplayMoneyLabel(
                                state.annualPremium,
                              ),
                            ),
                          ],
                          showDividers: false,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space20),
                    AppSectionHeader(
                      title: '家庭成员保障',
                      trailing: SfButton(
                        onPressed: () => context.push('/insurance/members'),
                        label: '查看详情',
                        style: const SfButtonStyle.borderless(),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.space8),
                    if (state.overview.members.isEmpty)
                      AppSurface(
                        variant: AppSurfaceVariant.outlined,
                        child: AppEmptyState(
                          title: '还没有家庭成员',
                          message: '先添加成员，再为家人记录商业保险和社保信息。',
                          icon: const Icon(RemixIcons.user_heart_line),
                          layout: AppEmptyStateLayout.inline,
                          action: SfButton(
                            onPressed: () =>
                                context.push('/insurance/members/new'),
                            label: '添加成员',
                            leading: const Icon(RemixIcons.add_line),
                          ),
                        ),
                      )
                    else
                      InsuranceMemberStrip(
                        members: state.overview.members,
                        onMemberTap: (member) => context.push(
                          '/insurance/members/${member.insuredPersonId}',
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space16,
            AppSpacing.space8,
            AppSpacing.space16,
            AppSpacing.space12,
          ),
          child: SfButton(
            onPressed: value == null
                ? null
                : () => context.push(
                    hasMembers
                        ? '/insurance/commercial/new'
                        : '/insurance/members/new',
                  ),
            label: hasMembers ? '添加保单' : '添加成员',
            leading: const Icon(RemixIcons.add_line),
            style: const SfButtonStyle.primary(
              constraints: BoxConstraints(
                minWidth: double.infinity,
                minHeight: AppComponentTokens.controlMinHeight,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
