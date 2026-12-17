import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/token/typography.dart';
import 'package:smartflow/design_system/util/app_disabled_opacity.dart';
import 'package:smartflow/design_system/widget/selection/choice_surface/choice_surface.dart';

class AppChoiceChipOption<T> {
  const AppChoiceChipOption({required this.value, required this.label});

  final T value;
  final String label;
}

enum AppChoiceChipLayout { wrap, equalWidth }

enum AppChoiceChipSize {
  regular(AppSpacing.space8),
  compact(AppSpacing.space6);

  const AppChoiceChipSize(this.spacing);

  final double spacing;

  double minHeight(BuildContext context) {
    if (this == regular) return AppSpacing.space32;
    final scaledLineHeight = MediaQuery.textScalerOf(
      context,
    ).scale(AppTypography.fontSizeSm * 1.2);
    final paddedHeight = scaledLineHeight + AppSpacing.space12;
    return paddedHeight > AppSpacing.space32
        ? paddedHeight
        : AppSpacing.space32;
  }
}

/// A compact single-choice control for short, mutually exclusive options.
class AppChoiceChipGroup<T> extends StatelessWidget {
  const AppChoiceChipGroup({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
    this.layout = AppChoiceChipLayout.wrap,
    this.size = AppChoiceChipSize.regular,
    this.enabled = true,
  }) : assert(options.length > 0, '选项至少需要一个');

  final List<AppChoiceChipOption<T>> options;
  final T selected;
  final ValueChanged<T>? onChanged;
  final AppChoiceChipLayout layout;
  final AppChoiceChipSize size;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final interactive = enabled && onChanged != null;
    final spacing = size.spacing;
    final chips = [
      for (final option in options)
        _ChoiceChip(
          label: option.label,
          selected: option.value == selected,
          size: size,
          onTap: interactive ? () => onChanged!(option.value) : null,
        ),
    ];

    final content = switch (layout) {
      AppChoiceChipLayout.wrap => Wrap(
        spacing: spacing,
        runSpacing: spacing,
        children: chips,
      ),
      AppChoiceChipLayout.equalWidth => Row(
        children: [
          for (var index = 0; index < chips.length; index++) ...[
            if (index > 0) SizedBox(width: spacing),
            Expanded(child: chips[index]),
          ],
        ],
      ),
    };
    return interactive ? content : AppDisabledOpacity.wrap(context, content);
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.size,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final AppChoiceChipSize size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;
    final compact = size == AppChoiceChipSize.compact;
    return ChoiceSurface(
      selected: selected,
      label: label,
      onTap: onTap,
      background: colors.surfaceContainerLowest,
      shape: StadiumBorder(
        side: BorderSide(
          width: AppComponentTokens.outlineWidth,
          color: colors.outlineVariant,
        ),
      ),
      selectedShape: StadiumBorder(
        side: BorderSide(
          width: AppComponentTokens.focusedOutlineWidth,
          color: colors.primary,
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: size.minHeight(context)),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? AppSpacing.space6 : AppSpacing.space14,
            vertical: AppSpacing.space6,
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.appTextStyles.formValue.copyWith(
                color: foreground,
                fontSize: compact
                    ? AppTypography.fontSizeXs
                    : AppTypography.fontSizeMd,
                height: compact ? 1.2 : null,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
