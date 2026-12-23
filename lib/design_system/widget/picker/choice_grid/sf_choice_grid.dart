import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/util/app_disabled_opacity.dart';
import 'package:smartflow/design_system/widget/action/press_feedback/sf_press_feedback.dart';
import 'package:smartflow/design_system/widget/list/section_header/app_section_header.dart';
import 'package:smartflow/design_system/widget/picker/choice_grid/choice_surface.dart';

typedef SfChoiceIconBuilder =
    Widget Function(BuildContext context, double size);

class SfChoiceGridGroup<T> {
  const SfChoiceGridGroup({required this.id, required this.items, this.label});

  final String id;
  final String? label;
  final List<SfChoiceGridItem<T>> items;
}

class SfChoiceGridItem<T> {
  const SfChoiceGridItem({
    required this.id,
    required this.value,
    required this.label,
    this.iconBuilder,
    this.enabled = true,
  });

  final String id;
  final T value;
  final String label;
  final SfChoiceIconBuilder? iconBuilder;
  final bool enabled;
}

class SfChoiceGrid<T> extends StatelessWidget {
  const SfChoiceGrid({
    required this.groups,
    required this.onSelected,
    super.key,
    this.selectedId,
    this.minItemWidth = AppComponentTokens.choiceGridMinItemWidth,
    this.iconSize = AppSpacing.space20,
  }) : selectedIds = const {},
       onSelectionChanged = null,
       _multiple = false;

  const SfChoiceGrid.multiple({
    required this.groups,
    required this.selectedIds,
    this.onSelectionChanged,
    super.key,
    this.minItemWidth = AppComponentTokens.choiceGridMinItemWidth,
    this.iconSize = AppSpacing.space20,
  }) : selectedId = null,
       onSelected = null,
       _multiple = true;

  final List<SfChoiceGridGroup<T>> groups;
  final ValueChanged<SfChoiceGridItem<T>>? onSelected;
  final String? selectedId;
  final double minItemWidth;
  final double iconSize;
  final Set<String> selectedIds;
  final ValueChanged<Set<String>>? onSelectionChanged;
  final bool _multiple;

  @override
  Widget build(BuildContext context) {
    final visibleGroups = [
      for (final group in groups)
        if (group.items.isNotEmpty) group,
    ];
    if (visibleGroups.isEmpty) return const SizedBox.shrink();

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var index = 0; index < visibleGroups.length; index++) ...[
          if (index > 0) const SizedBox(height: AppSpacing.space12),
          if (visibleGroups[index].label case final label?
              when label.isNotEmpty) ...[
            AppSectionHeader(
              key: ValueKey('app-choice-grid-group-${visibleGroups[index].id}'),
              title: label,
            ),
            const SizedBox(height: AppSpacing.space8),
          ],
          _ChoiceGroupGrid<T>(
            group: visibleGroups[index],
            selectedId: selectedId,
            selectedIds: selectedIds,
            multiple: _multiple,
            onSelected: onSelected,
            onSelectionChanged: onSelectionChanged,
            minItemWidth: minItemWidth,
            iconSize: iconSize,
          ),
        ],
      ],
    );
    return onSelected == null && onSelectionChanged == null
        ? AppDisabledOpacity.wrap(context, content)
        : content;
  }
}

class _ChoiceGroupGrid<T> extends StatelessWidget {
  const _ChoiceGroupGrid({
    required this.group,
    required this.selectedId,
    required this.selectedIds,
    required this.multiple,
    required this.onSelected,
    required this.onSelectionChanged,
    required this.minItemWidth,
    required this.iconSize,
  });

  final SfChoiceGridGroup<T> group;
  final String? selectedId;
  final Set<String> selectedIds;
  final bool multiple;
  final ValueChanged<SfChoiceGridItem<T>>? onSelected;
  final ValueChanged<Set<String>>? onSelectionChanged;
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

  Widget _buildItem(BuildContext context, SfChoiceGridItem<T> item) {
    final colors = Theme.of(context).colorScheme;
    final selected = multiple
        ? selectedIds.contains(item.id)
        : item.id == selectedId;
    final foreground = selected ? colors.onPrimaryContainer : colors.onSurface;
    final VoidCallback? onTap = !item.enabled
        ? null
        : multiple && onSelectionChanged != null
        ? () {
            final next = Set<String>.of(selectedIds);
            selected ? next.remove(item.id) : next.add(item.id);
            onSelectionChanged!(Set.unmodifiable(next));
          }
        : onSelected == null
        ? null
        : () => onSelected!(item);

    final content = SfPressSurface(
      scaleEnabled: true,
      followPointer: false,
      enabled: onTap != null,
      pressDepth: .04,
      child: ChoiceSurface(
        selected: selected,
        label: item.label,
        background: colors.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.radiusLg),
        ),
        selectedShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.radiusXl),
        ),
        inkKey: ValueKey('app-choice-grid-item-${group.id}-${item.id}'),
        onTap: onTap,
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
                if (item.iconBuilder case final iconBuilder?) ...[
                  SizedBox.square(
                    dimension: iconSize,
                    child: IconTheme.merge(
                      data: IconThemeData(color: foreground, size: iconSize),
                      child: iconBuilder(context, iconSize),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space4),
                ],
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
    );
    return AppDisabledOpacity.boundary(
      context,
      enabled: item.enabled,
      child: content,
    );
  }
}
