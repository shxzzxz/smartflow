import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import '../../../util/app_motion_builder.dart';
import '../../../token/header.dart';
import '../../feedback/badge/sf_badge.dart';

import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/elevation.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/surface/surface_material/sf_surface_material.dart';

enum SfBottomNavigationVariant { fixed, floating }

enum SfNavigationLabelBehavior { all, selectedOnly, none }

@immutable
class SfNavigationDestination<T> {
  const SfNavigationDestination({
    required this.value,
    required this.label,
    required this.icon,
    this.selectedIcon,
    this.enabled = true,
    this.showBadge = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final IconData? selectedIcon;
  final bool enabled, showBadge;
}

/// 按稳定值选择一级目的地。布局、材质和标签策略可独立配置。
class SfBottomNavigationBar<T> extends StatelessWidget {
  const SfBottomNavigationBar({
    super.key,
    required this.destinations,
    required this.selected,
    this.onDestinationSelected,
    this.variant = SfBottomNavigationVariant.fixed,
    this.material = SfSurfaceFinish.auto,
    this.labelBehavior = SfNavigationLabelBehavior.all,
  });

  final List<SfNavigationDestination<T>> destinations;
  final T selected;
  final ValueChanged<T>? onDestinationSelected;
  final SfBottomNavigationVariant variant;
  final SfSurfaceFinish material;
  final SfNavigationLabelBehavior labelBehavior;

  @override
  Widget build(BuildContext context) {
    assert(destinations.isNotEmpty, '至少需要一个导航目的地');
    assert(
      destinations.any((destination) => destination.value == selected),
      '选中值必须属于 destinations',
    );

    assert(
      destinations.map((item) => item.value).toSet().length ==
          destinations.length,
      '目的地标识必须唯一',
    );
    final resolvedMaterial = material.resolve(
      context,
      automatic: variant == SfBottomNavigationVariant.floating
          ? SfSurfaceFinish.glass
          : SfSurfaceFinish.flat,
    );
    final items = Row(
      children: [
        for (final destination in destinations)
          _NavigationItem(
            destination: destination,
            selected: selected == destination.value,
            labelBehavior: labelBehavior,
            onTap: onDestinationSelected == null || !destination.enabled
                ? null
                : () => onDestinationSelected!(destination.value),
          ),
      ],
    );

    final bar = _NavigationSurface(
      variant: variant,
      material: resolvedMaterial,
      child: items,
    );
    if (variant == SfBottomNavigationVariant.fixed) {
      return SafeArea(top: false, child: bar);
    }
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space16,
          0,
          AppSpacing.space16,
          AppComponentTokens.frostedNavigationBarMargin,
        ),
        child: bar,
      ),
    );
  }
}

class _NavigationSurface extends StatelessWidget {
  const _NavigationSurface({
    required this.variant,
    required this.material,
    required this.child,
  });

  final SfBottomNavigationVariant variant;
  final SfSurfaceFinish material;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final floating = variant == SfBottomNavigationVariant.floating;
    final radius = BorderRadius.circular(
      floating ? AppComponentTokens.frostedNavigationBarRadius : 0,
    );
    final glass = AppChromeTheme.of(context).navigationGlass;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: AppComponentTokens.navigationBarHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space8,
          vertical: AppSpacing.space8,
        ),
        child: child,
      ),
    );
    final surfaceColor = colors.surfaceContainerLowest;
    final surface = material == SfSurfaceFinish.glass
        ? BackdropFilter(
            filter: ImageFilter.compose(
              outer: ColorFilter.saturation(glass.saturation),
              inner: ImageFilter.blur(
                sigmaX: glass.blurSigma,
                sigmaY: glass.blurSigma,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: surfaceColor.withValues(alpha: glass.backgroundOpacity),
              ),
              child: content,
            ),
          )
        : SfSurfaceLayer(
            material: material,
            backdrop: true,
            shape: RoundedRectangleBorder(borderRadius: radius),
            color: surfaceColor,
            child: content,
          );

    final edge = BorderSide(
      color: colors.outlineVariant.withValues(
        alpha: AppComponentTokens.mutedOutlineOpacity,
      ),
      width: AppComponentTokens.outlineWidth,
    );
    return Container(
      key: ValueKey(
        floating
            ? 'frosted-glass-bottom-navigation'
            : 'classic-bottom-navigation',
      ),
      decoration: BoxDecoration(
        borderRadius: radius,

        boxShadow: floating
            ? [
                BoxShadow(
                  color: colors.shadow.withValues(alpha: glass.shadowOpacity),
                  blurRadius: AppElevation.surfaceShadowBlur,
                  offset: AppElevation.surfaceShadowOffset,
                ),
              ]
            : null,
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: floating ? Border.fromBorderSide(edge) : Border(top: edge),
      ),
      child: ClipRRect(borderRadius: radius, child: surface),
    );
  }
}

class _NavigationItem<T> extends StatelessWidget {
  const _NavigationItem({
    required this.destination,
    required this.selected,
    required this.labelBehavior,
    required this.onTap,
  });

  final SfNavigationDestination<T> destination;
  final bool selected;
  final SfNavigationLabelBehavior labelBehavior;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reducedMotion ? Duration.zero : AppMotion.durationStandard;
    final showLabel = switch (labelBehavior) {
      SfNavigationLabelBehavior.all => true,
      SfNavigationLabelBehavior.selectedOnly => selected,
      SfNavigationLabelBehavior.none => false,
    };
    final labelStyle = context.appTextStyles.navigationLabel;
    final enabled = onTap != null;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        enabled: enabled,
        label: destination.label,
        onTap: onTap,
        excludeSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(AppRadius.radiusLg),
            child: SizedBox(
              height: AppComponentTokens.controlMinHeight,
              child: AppMotionBuilder<double>(
                duration: duration,
                tween: Tween(end: selected ? 1.0 : 0.0),
                builder: (context, progress, _) {
                  final color = enabled
                      ? Color.lerp(
                          colors.onSurfaceVariant,
                          colors.primary,
                          progress,
                        )!
                      : colors.onSurface.withValues(
                          alpha: AppComponentTokens.disabledContentOpacity,
                        );
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        height: AppSpacing.space28,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width:
                                  AppHeaderTokens.destinationIndicatorWidth *
                                  progress,
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: colors.primary.withValues(
                                    alpha:
                                        AppComponentTokens
                                            .selectedContainerOpacity *
                                        progress,
                                  ),
                                  shape: const StadiumBorder(),
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                            SfBadge.dot(
                              visible: destination.showBadge,
                              child: AnimatedSwitcher(
                                key: ValueKey(reducedMotion),
                                duration: reducedMotion
                                    ? Duration.zero
                                    : AppMotion.durationFast,
                                switchInCurve: AppMotion.dialogDecelerate,
                                child: Icon(
                                  selected
                                      ? destination.selectedIcon ??
                                            destination.icon
                                      : destination.icon,
                                  key: ValueKey(selected),
                                  size: AppComponentTokens.bottomBarIconSize,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (labelBehavior != SfNavigationLabelBehavior.none)
                        ClipRect(
                          child: Align(
                            heightFactor:
                                labelBehavior == SfNavigationLabelBehavior.all
                                ? 1
                                : progress,
                            child: showLabel || progress > 0
                                ? SizedBox(
                                    height: AppSpacing.space20,
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        destination.label,
                                        maxLines: 1,
                                        style: labelStyle.copyWith(
                                          color: color,
                                        ),
                                      ),
                                    ),
                                  )
                                : const SizedBox.shrink(),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
