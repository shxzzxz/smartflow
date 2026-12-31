import 'package:flutter/material.dart';
import 'package:remixicon/remixicon.dart';

import '../../../design_system/theme/app_text_styles.dart';
import '../../../design_system/token/component.dart';
import '../../../design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/feature/shared/widget/icon/business_icon_bubble.dart';
import '../presentation/profile_menu.dart';

class ProfileGroupCard extends StatelessWidget {
  const ProfileGroupCard({required this.group, super.key});

  final ProfileMenuGroup group;

  @override
  Widget build(BuildContext context) {
    if (group.layout == ProfileGroupLayout.list) {
      return SfListSection(
        title: group.title,
        children: [
          for (final entry in group.entries) _profileListItem(context, entry),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space8,
      children: [
        SfSectionHeader(title: group.title),
        SfCard(
          padding: EdgeInsets.zero,
          child: _ProfileGrid(entries: group.entries),
        ),
      ],
    );
  }
}

class _ProfileGrid extends StatelessWidget {
  const _ProfileGrid({required this.entries});

  final List<ProfileMenuEntry> entries;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final minCrossAxisSpacing = AppSpacing.space4;
        final minTileWidth =
            AppComponentTokens.profileGridMinTileWidth *
            textScale.clamp(1, 1.5);
        final maxByWidth =
            ((constraints.maxWidth + minCrossAxisSpacing) /
                    (minTileWidth + minCrossAxisSpacing))
                .floor()
                .clamp(1, entries.length)
                .toInt();
        final columns = profileGridColumnCount(
          entryCount: entries.length,
          maxColumns: maxByWidth,
        );
        final tileHeight = MediaQuery.textScalerOf(context)
            .scale(AppComponentTokens.profileGridTileMainExtent)
            .clamp(
              AppComponentTokens.profileGridTileMainExtent,
              AppComponentTokens.profileGridTileMainExtent * 1.5,
            )
            .toDouble();
        final tileWidth =
            (constraints.maxWidth - (columns - 1) * minCrossAxisSpacing) /
            columns;
        final rows = (entries.length / columns).ceil();
        final height = rows * tileHeight + (rows - 1) * minCrossAxisSpacing;

        return SizedBox(
          height: height,
          child: GridView.builder(
            padding: EdgeInsets.zero,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: entries.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisExtent: tileHeight,
              mainAxisSpacing: minCrossAxisSpacing,
              crossAxisSpacing: minCrossAxisSpacing,
            ),
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Semantics(
                key: ValueKey('profile-grid-entry-${entry.title}'),
                button: true,
                label: entry.title,
                child: BusinessIconTile(
                  extent: tileWidth,
                  minHeight: tileHeight,
                  alignment: Alignment.center,
                  onTap: entry.onTap,
                  child: BusinessIconBubble(
                    size: AppSpacing.space40,
                    label: entry.title,
                    labelSpacing: AppSpacing.space6,
                    bubbleColor: Theme.of(context).colorScheme.primary
                        .withValues(
                          alpha: AppComponentTokens.selectedContainerOpacity,
                        ),
                    iconColor: Theme.of(context).colorScheme.primary,
                    child: Icon(
                      profileIconFor(entry.iconKey),
                      size: AppSpacing.space24,
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

Widget _profileListItem(BuildContext context, ProfileMenuEntry entry) {
  final colors = Theme.of(context).colorScheme;
  return SfListItem.navigation(
    key: ValueKey('profile-entry-row-${entry.title}'),
    title: entry.title,
    style: const SfListItemStyle(leadingWidth: AppSpacing.space32),
    onTap: entry.onTap,
    leading: BusinessIconBubble(
      size: AppSpacing.space32,
      bubbleColor: colors.primary.withValues(
        alpha: AppComponentTokens.selectedContainerOpacity,
      ),
      iconColor: colors.primary,
      child: Icon(profileIconFor(entry.iconKey), size: AppSpacing.space24),
    ),
    trailing: entry.value == null
        ? null
        : Text(
            entry.value!,
            key: ValueKey('profile-entry-value-${entry.title}'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: context.appTextStyles.listSupporting,
          ),
  );
}

IconData profileIconFor(String iconKey) => switch (iconKey) {
  'capture' => RemixIcons.screenshot_2_line,
  'recognition_rules' => RemixIcons.filter_3_line,
  'category' => RemixIcons.apps_2_line,
  'book' => RemixIcons.book_open_line,
  'tag' => RemixIcons.price_tag_3_line,
  'counterparty' => RemixIcons.user_shared_line,
  'amortization' => RemixIcons.calendar_schedule_line,
  'calculator' => RemixIcons.calculator_line,
  'settings' => RemixIcons.settings_3_line,
  'insurance' => RemixIcons.shield_user_line,
  'installment_product' => RemixIcons.file_list_3_line,
  'reference_rate' => RemixIcons.percent_line,
  'import' => RemixIcons.file_excel_2_line,
  'icon_management' => RemixIcons.image_add_line,
  'cleanup' => RemixIcons.delete_bin_6_line,
  'backup' => RemixIcons.shield_check_line,
  'manual' => RemixIcons.book_open_line,
  'version' => RemixIcons.download_cloud_2_line,
  'components' => Icons.widgets_outlined,
  'logs' => RemixIcons.file_list_3_line,
  _ => RemixIcons.question_line,
};
