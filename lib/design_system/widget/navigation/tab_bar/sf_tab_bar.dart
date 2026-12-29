import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/navigation/top_app_bar/sf_top_app_bar_control_surface.dart';

/// intrinsic 按文字宽度居中排列，放不下时可左右滚动。scroll 从起始边排列。
enum SfTabBarLayout { equal, intrinsic, scroll }

enum SfTabBarVariant { underline, pill, text }

/// 页面内容导航。使用 [TabController] 时，指示器会跟随 TabBarView 的滑动。
class SfTabBar extends StatelessWidget {
  const SfTabBar({
    required this.labels,
    super.key,
    this.controller,
    this.onTap,
    this.variant = SfTabBarVariant.pill,
    this.layout = SfTabBarLayout.intrinsic,
  });

  final List<String> labels;
  final TabController? controller;
  final ValueChanged<int>? onTap;
  final SfTabBarVariant variant;
  final SfTabBarLayout layout;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final tabController = controller ?? DefaultTabController.of(context);
    assert(tabController.length == labels.length);

    final tabBar = TabBar(
      controller: tabController,
      onTap: onTap,
      isScrollable: layout != SfTabBarLayout.equal,
      tabAlignment: switch (layout) {
        SfTabBarLayout.equal => TabAlignment.fill,
        SfTabBarLayout.intrinsic => TabAlignment.center,
        SfTabBarLayout.scroll => TabAlignment.start,
      },
      dividerHeight: 0,
      indicatorAnimation: MediaQuery.disableAnimationsOf(context)
          ? TabIndicatorAnimation.linear
          : TabIndicatorAnimation.elastic,
      splashBorderRadius: BorderRadius.circular(AppRadius.radiusFull),
      dividerColor: Colors.transparent,
      labelColor: colors.primary,
      unselectedLabelColor: colors.onSurfaceVariant,
      labelStyle: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      unselectedLabelStyle: Theme.of(context).textTheme.labelLarge,
      labelPadding: EdgeInsets.symmetric(
        horizontal: variant == SfTabBarVariant.pill
            ? AppSpacing.space16
            : AppSpacing.space12,
      ),
      indicatorSize: variant == SfTabBarVariant.pill
          ? TabBarIndicatorSize.tab
          : TabBarIndicatorSize.label,
      indicator: switch (variant) {
        SfTabBarVariant.underline => UnderlineTabIndicator(
          borderSide: BorderSide(
            color: colors.primary,
            width: AppSpacing.space2,
          ),
        ),
        SfTabBarVariant.pill => BoxDecoration(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppRadius.radiusFull),
        ),
        SfTabBarVariant.text => const BoxDecoration(),
      },
      tabs: [
        for (final label in labels)
          Tab(
            height: variant == SfTabBarVariant.pill
                ? AppSpacing.space32
                : AppSpacing.space40,
            child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
      ],
    );

    if (variant != SfTabBarVariant.pill) return tabBar;

    final track = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withValues(
          alpha: AppComponentTokens.segmentedControlTrackOpacity,
        ),
        borderRadius: BorderRadius.circular(AppRadius.radiusFull),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space4),
        child: tabBar,
      ),
    );
    final pill = SfTopAppBarControlSurface(
      borderRadius: AppRadius.radiusFull,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.radiusFull),
        child: track,
      ),
    );
    return layout == SfTabBarLayout.intrinsic
        ? Align(widthFactor: 1, heightFactor: 1, child: pill)
        : pill;
  }
}
