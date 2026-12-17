import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/component.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/app_disabled_opacity.dart';
import 'package:smartflow/design_system/widget/display/app_frosted_surface.dart';
import 'package:smartflow/design_system/widget/navigation/app_header_appearance_scope.dart';
import 'package:smartflow/design_system/widget/navigation/app_header_control_surface.dart';
import 'package:smartflow/design_system/widget/menu/app_header_select_button.dart';
import 'package:smartflow/design_system/widget/menu/app_select.dart';

enum AppSegmentedControlVariant {
  filled,
  translucent,
  frosted,
  header,
  adaptiveHeader,
}

enum AppSegmentedControlLayout { compact, expanded }

class AppSegment<T> {
  const AppSegment({required this.value, required this.label});

  final T value;
  final String label;
}

/// 滑动胶囊分段控件：浅色轨道内等宽格子，选中胶囊滑动切换。
/// 用于筛选、表单和图表卡片；[onChanged] 为空时禁用交互。
class AppSlidingSegmentedControl<T> extends StatelessWidget {
  const AppSlidingSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
    this.textStyle,
    this.variant = AppSegmentedControlVariant.filled,
    this.layout = AppSegmentedControlLayout.compact,
  }) : assert(segments.length >= 2, '分段控件至少需要两个选项');

  final List<AppSegment<T>> segments;
  final T selected;
  final ValueChanged<T>? onChanged;
  final TextStyle? textStyle;
  final AppSegmentedControlVariant variant;

  /// 铺满有界的可用宽度；标签放不下时保留最小项宽并允许横向滚动。
  final AppSegmentedControlLayout layout;

  bool get _isHeader =>
      variant == AppSegmentedControlVariant.header ||
      variant == AppSegmentedControlVariant.adaptiveHeader;

  @override
  Widget build(BuildContext context) {
    final control = _buildLayout(context);
    return onChanged == null
        ? AppDisabledOpacity.wrap(context, control)
        : control;
  }

  Widget _buildLayout(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final frosted =
        variant == AppSegmentedControlVariant.frosted ||
        (_isHeader && AppHeaderAppearanceScope.of(context).usesGlassHeader);
    final headerTypography = _isHeader || frosted;
    final selectedStyle =
        (textStyle ??
                (headerTypography
                    ? context.appTextStyles.segmentedControlLabel(
                        selected: true,
                      )
                    : context.appTextStyles.quickActionLabel(selected: true)))
            .copyWith(
              color: headerTypography ? colors.primary : colors.onSurface,
            );
    final unselectedStyle =
        (textStyle ??
                (headerTypography
                    ? context.appTextStyles.segmentedControlLabel(
                        selected: false,
                      )
                    : context.appTextStyles.quickActionLabel(selected: false)))
            .copyWith(color: colors.onSurfaceVariant);
    final cellSize = _measureCell(context, selectedStyle);

    if (variant == AppSegmentedControlVariant.adaptiveHeader ||
        layout == AppSegmentedControlLayout.expanded) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final minimumWidth =
              cellSize.width * segments.length + AppSpacing.space2 * 2;
          if (variant == AppSegmentedControlVariant.adaptiveHeader &&
              minimumWidth > constraints.maxWidth) {
            final current = segments.firstWhere(
              (segment) => segment.value == selected,
            );
            return MergeSemantics(
              child: Semantics(
                selected: true,
                child: AppHeaderControlSurface(
                  child: AppHeaderSelectButton<T>(
                    label: current.label,
                    tooltip: '选择：${current.label}',
                    value: selected,
                    onChanged: onChanged,
                    options: [
                      for (final segment in segments)
                        AppSelectOption(
                          value: segment.value,
                          label: segment.label,
                        ),
                    ],
                    maxWidth: constraints.maxWidth,
                    showDropdownIcon: true,
                    textStyle: selectedStyle,
                  ),
                ),
              ),
            );
          }
          final expanded =
              layout == AppSegmentedControlLayout.expanded &&
              constraints.hasBoundedWidth;
          final fittedCellSize = expanded
              ? Size(
                  math.max(
                    cellSize.width,
                    (constraints.maxWidth - AppSpacing.space2 * 2) /
                        segments.length,
                  ),
                  cellSize.height,
                )
              : cellSize;
          final control = _buildControl(
            context,
            fittedCellSize,
            selectedStyle,
            unselectedStyle,
            frosted,
          );
          if (expanded && minimumWidth > constraints.maxWidth) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: control,
            );
          }
          return control;
        },
      );
    }
    return _buildControl(
      context,
      cellSize,
      selectedStyle,
      unselectedStyle,
      frosted,
    );
  }

  Widget _buildControl(
    BuildContext context,
    Size cellSize,
    TextStyle selectedStyle,
    TextStyle unselectedStyle,
    bool frosted,
  ) {
    final theme = Theme.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final colors = theme.colorScheme;
    final translucent = variant == AppSegmentedControlVariant.translucent;
    final headerTypography = _isHeader || frosted;
    final selectedIndex = segments.indexWhere(
      (segment) => segment.value == selected,
    );
    assert(selectedIndex >= 0, '选中值必须在 segments 内');
    final control = Padding(
      padding: const EdgeInsets.all(AppSpacing.space2),
      child: SizedBox(
        width: cellSize.width * segments.length,
        height: cellSize.height,
        child: Stack(
          children: [
            AnimatedPositionedDirectional(
              key: ValueKey(reduceMotion),
              duration: reduceMotion
                  ? Duration.zero
                  : AppMotion.durationStandard,
              curve: AppMotion.curveDecelerate,
              start: cellSize.width * math.max(0, selectedIndex),
              width: cellSize.width,
              height: cellSize.height,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: frosted
                      ? colors.primary.withValues(
                          alpha: AppComponentTokens.selectedContainerOpacity,
                        )
                      : translucent && theme.brightness == Brightness.dark
                      ? colors.surfaceContainerHigh
                      : colors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(AppRadius.radiusFull),
                  boxShadow: headerTypography
                      ? null
                      : [
                          BoxShadow(
                            color: colors.shadow.withValues(
                              alpha: AppComponentTokens.controlOverlayOpacity,
                            ),
                            blurRadius: AppSpacing.space4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                ),
              ),
            ),
            Row(
              children: [
                for (final segment in segments)
                  _SegmentCell(
                    label: segment.label,
                    width: cellSize.width,
                    selected: segment.value == selected,
                    style: segment.value == selected
                        ? selectedStyle
                        : unselectedStyle,
                    onTap: onChanged == null
                        ? null
                        : () => onChanged?.call(segment.value),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
    if (frosted) {
      return _isHeader
          ? AppHeaderControlSurface(child: control)
          : AppFrostedSurface(child: control);
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        color: translucent
            ? colors.surfaceContainerLowest.withValues(
                alpha: AppComponentTokens.segmentedControlTrackOpacity,
              )
            : colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.radiusFull),
      ),
      child: control,
    );
  }

  /// 以选中态字重测量最宽标签，等宽格子保证胶囊定位与切换时布局稳定。
  Size _measureCell(BuildContext context, TextStyle style) {
    final textScaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    var width = 0.0;
    var height = 0.0;
    for (final segment in segments) {
      final painter = TextPainter(
        text: TextSpan(text: segment.label, style: style),
        textDirection: direction,
        textScaler: textScaler,
        maxLines: 1,
      )..layout();
      width = math.max(width, painter.width);
      height = math.max(height, painter.height);
      painter.dispose();
    }
    final horizontalPadding =
        variant == AppSegmentedControlVariant.adaptiveHeader
        ? AppSpacing.space6
        : AppSpacing.space10;
    return Size(
      width + horizontalPadding * 2,
      math.max(
        variant == AppSegmentedControlVariant.filled ||
                variant == AppSegmentedControlVariant.translucent
            ? AppSpacing.space28
            : AppSpacing.space32,
        height + AppSpacing.space6 * 2,
      ),
    );
  }
}

class _SegmentCell extends StatelessWidget {
  const _SegmentCell({
    required this.label,
    required this.width,
    required this.selected,
    required this.style,
    required this.onTap,
  });

  final String label;
  final double width;
  final bool selected;
  final TextStyle style;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      button: true,
      selected: selected,
      enabled: onTap != null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.radiusFull),
          child: SizedBox(
            width: width,
            height: double.infinity,
            child: Center(
              child: AnimatedDefaultTextStyle(
                key: ValueKey(reduceMotion),
                duration: reduceMotion
                    ? Duration.zero
                    : AppMotion.durationStandard,
                curve: AppMotion.curveDecelerate,
                style: style,
                child: Text(label, maxLines: 1),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
