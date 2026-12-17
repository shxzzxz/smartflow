import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_chrome_theme.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/elevation.dart';
import 'package:smartflow/design_system/token/spacing.dart';

@immutable
class AppBottomNavigationDestination<T> {
  const AppBottomNavigationDestination({
    required this.value,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final T value;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class AppBottomNavigationBar<T> extends StatelessWidget {
  const AppBottomNavigationBar({
    super.key,
    required this.style,
    required this.destinations,
    required this.selected,
    required this.showLabels,
    this.onDestinationSelected,
  });

  final AppChromeStyle style;
  final List<AppBottomNavigationDestination<T>> destinations;
  final T selected;
  final bool showLabels;
  final ValueChanged<T>? onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final items = Row(
      children: [
        for (final destination in destinations)
          _BottomNavItem(
            icon: destination.icon,
            selectedIcon: destination.selectedIcon,
            label: destination.label,
            showLabel: showLabels,
            selected: selected == destination.value,
            onTap: onDestinationSelected == null
                ? null
                : () => onDestinationSelected!(destination.value),
          ),
      ],
    );

    return switch (style) {
      AppChromeStyle.classic => _buildClassic(context, items),
      AppChromeStyle.frostedGlass => _buildFrostedGlass(context, items),
    };
  }

  Widget _buildClassic(BuildContext context, Widget items) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Container(
        key: const ValueKey('classic-bottom-navigation'),
        constraints: const BoxConstraints(
          minHeight: AppComponentTokens.navigationBarHeight,
        ),
        decoration: BoxDecoration(
          color: colors.surfaceContainerLowest,
          border: Border(
            top: BorderSide(
              color: colors.outlineVariant.withValues(
                alpha: AppComponentTokens.mutedOutlineOpacity,
              ),
            ),
          ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.space8,
          vertical: AppSpacing.space8,
        ),
        child: items,
      ),
    );
  }

  Widget _buildFrostedGlass(BuildContext context, Widget items) {
    final glass = AppChromeTheme.of(context).navigationGlass;
    final colors = Theme.of(context).colorScheme;
    final borderRadius = BorderRadius.circular(
      AppComponentTokens.frostedNavigationBarRadius,
    );
    final backdropFilter = ImageFilter.compose(
      outer: ColorFilter.saturation(glass.saturation),
      inner: ImageFilter.blur(sigmaX: glass.blurSigma, sigmaY: glass.blurSigma),
    );
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space16,
          0,
          AppSpacing.space16,
          AppComponentTokens.frostedNavigationBarMargin,
        ),
        child: Container(
          key: const ValueKey('frosted-glass-bottom-navigation'),
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            boxShadow: [
              BoxShadow(
                color: colors.shadow.withValues(alpha: glass.shadowOpacity),
                blurRadius: AppElevation.surfaceShadowBlur,
                offset: AppElevation.surfaceShadowOffset,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: borderRadius,
            child: BackdropFilter(
              filter: backdropFilter,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLowest.withValues(
                    alpha: glass.backgroundOpacity,
                  ),
                  borderRadius: borderRadius,
                  border: Border.all(
                    color: colors.outlineVariant.withValues(
                      alpha: AppComponentTokens.mutedOutlineOpacity,
                    ),
                    width: AppComponentTokens.outlineWidth,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppComponentTokens.navigationBarHeight,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space8,
                      vertical: AppSpacing.space8,
                    ),
                    child: items,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.showLabel,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool showLabel;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = selected ? colors.primary : colors.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: showLabel ? null : label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.space8),
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: showLabel ? AppSpacing.space4 : AppSpacing.space8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? selectedIcon : icon,
                  color: color,
                  size: AppComponentTokens.bottomBarIconSize,
                ),
                if (showLabel) ...[
                  const SizedBox(height: AppSpacing.space4),
                  Text(
                    label,
                    style: context.appTextStyles.navigationLabel.copyWith(
                      color: color,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
