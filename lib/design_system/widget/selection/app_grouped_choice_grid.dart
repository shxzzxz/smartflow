import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';

typedef AppChoiceIconBuilder =
    Widget Function(BuildContext context, double size);

class AppChoiceGridGroup<T> {
  const AppChoiceGridGroup({
    required this.id,
    required this.label,
    required this.items,
  });

  final String id;
  final String label;
  final List<AppChoiceGridItem<T>> items;
}

class AppChoiceGridItem<T> {
  const AppChoiceGridItem({
    required this.id,
    required this.value,
    required this.label,
    required this.iconBuilder,
  });

  final String id;
  final T value;
  final String label;
  final AppChoiceIconBuilder iconBuilder;
}

class AppGroupedChoiceGrid<T> extends StatelessWidget {
  const AppGroupedChoiceGrid({
    required this.groups,
    required this.onSelected,
    super.key,
    this.selectedId,
    this.minItemWidth = AppComponentTokens.choiceGridMinItemWidth,
    this.iconSize = AppSpacing.space20,
  });

  final List<AppChoiceGridGroup<T>> groups;
  final ValueChanged<AppChoiceGridItem<T>> onSelected;
  final String? selectedId;
  final double minItemWidth;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final visibleGroups = [
      for (final group in groups)
        if (group.items.isNotEmpty) group,
    ];
    if (visibleGroups.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < visibleGroups.length; index++) ...[
          if (index > 0) const SizedBox(height: AppSpacing.space12),
          AppSectionHeader(
            key: ValueKey('app-choice-grid-group-${visibleGroups[index].id}'),
            title: visibleGroups[index].label,
          ),
          const SizedBox(height: AppSpacing.space8),
          _AppChoiceGroupGrid<T>(
            group: visibleGroups[index],
            selectedId: selectedId,
            onSelected: onSelected,
            minItemWidth: minItemWidth,
            iconSize: iconSize,
          ),
        ],
      ],
    );
  }
}

class _AppChoiceGroupGrid<T> extends StatelessWidget {
  const _AppChoiceGroupGrid({
    required this.group,
    required this.selectedId,
    required this.onSelected,
    required this.minItemWidth,
    required this.iconSize,
  });

  final AppChoiceGridGroup<T> group;
  final String? selectedId;
  final ValueChanged<AppChoiceGridItem<T>> onSelected;
  final double minItemWidth;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    final effectiveMinWidth = (minItemWidth * textScale.clamp(1.0, 1.75))
        .toDouble();
    const spacing = AppSpacing.space8;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columnCount = math.max(
          1,
          ((constraints.maxWidth + spacing) / (effectiveMinWidth + spacing))
              .floor(),
        );
        final itemWidth =
            (constraints.maxWidth - (columnCount - 1) * spacing) / columnCount;

        return Column(
          key: ValueKey('app-choice-grid-${group.id}'),
          spacing: spacing,
          children: [
            for (
              var start = 0;
              start < group.items.length;
              start += columnCount
            )
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: spacing,
                  children: [
                    for (final item in group.items.getRange(
                      start,
                      math.min(start + columnCount, group.items.length),
                    ))
                      SizedBox(
                        width: itemWidth,
                        child: _buildItem(context, item),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildItem(BuildContext context, AppChoiceGridItem<T> item) {
    final colors = Theme.of(context).colorScheme;
    final selected = item.id == selectedId;
    final foreground = selected ? colors.primary : colors.onSurface;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: Material(
        color: selected
            ? colors.primary.withValues(
                alpha: AppComponentTokens.selectedContainerOpacity,
              )
            : colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.radiusMd),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('app-choice-grid-item-${group.id}-${item.id}'),
          onTap: () => onSelected(item),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppComponentTokens.choiceGridMinItemHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space4,
                vertical: AppSpacing.space6,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox.square(
                    dimension: iconSize,
                    child: IconTheme.merge(
                      data: IconThemeData(color: foreground, size: iconSize),
                      child: item.iconBuilder(context, iconSize),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space4),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.appTextStyles.iconGridLabel.copyWith(
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
