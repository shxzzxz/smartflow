import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/appearance.dart';
import 'package:smartflow/design_system/token/display.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/token/typography.dart';
import 'package:smartflow/design_system/widget/display/metric/sf_metric.dart';

import '../card/sf_card.dart';
import '../surface/sf_surface.dart';
import '../surface_material/sf_surface_material.dart';

enum SfSummaryCardVariant { surface, accent }

@immutable
class SfSummaryItem {
  const SfSummaryItem({
    required this.label,
    required this.value,
    this.valueColor,
    this.span = 1,
    this.maxLines = 1,
  }) : assert(span == 1 || span == 2),
       assert(maxLines > 0);

  final String label;
  final String value;
  final Color? valueColor;

  /// 辅助信息可占满一行；窄屏和大字号时所有辅助信息均独占一行。
  final int span;
  final int maxLines;
}

/// 页面概览与详情概览共用的标题、主要指标及辅助信息。
class SfSummaryCard extends StatelessWidget {
  const SfSummaryCard({
    required this.title,
    required this.mainItems,
    this.supportingItems = const [],
    this.trailing,
    this.onTap,
    this.onLongPress,
    this.enabled = true,
    this.pressFeedback = SfPressFeedback.tint,
    this.variant = SfSummaryCardVariant.surface,
    super.key,
  });

  final String title;
  final Widget? trailing;
  final VoidCallback? onTap, onLongPress;
  final bool enabled;
  final SfPressFeedback pressFeedback;
  final List<SfSummaryItem> mainItems;
  final List<SfSummaryItem> supportingItems;
  final SfSummaryCardVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = variant == SfSummaryCardVariant.accent;
    final backgroundColors = accent
        ? _accentColors(colors)
        : [colors.surfaceContainerLowest];
    final foreground = accent ? colors.onPrimary : colors.onSurface;
    return SfCard(
      title: title,
      trailing: trailing,
      onTap: onTap,
      onLongPress: onLongPress,
      enabled: enabled,
      pressFeedback: pressFeedback,
      variant: accent ? SfCardVariant.filled : SfCardVariant.outlined,
      style: SfCardStyle(
        titleStyle: context.appTextStyles.listTitle,
        foregroundColor: foreground,
        backgroundColor: backgroundColors.first,
        material: SfSurfaceFinish.flat,
        gradient: accent
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: backgroundColors,
              )
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (mainItems.isNotEmpty)
            _MainGrid(
              items: mainItems,
              foreground: accent ? foreground : null,
              backgroundColors: backgroundColors,
            ),
          if (supportingItems.isNotEmpty) ...[
            if (mainItems.isNotEmpty)
              const SizedBox(height: AppSpacing.space12),
            _SupportingGrid(
              items: supportingItems,
              foreground: accent ? foreground : null,
              backgroundColors: backgroundColors,
            ),
          ],
        ],
      ),
    );
  }
}

class _MainGrid extends StatelessWidget {
  const _MainGrid({
    required this.items,
    required this.foreground,
    required this.backgroundColors,
  });

  final List<SfSummaryItem> items;
  final Color? foreground;
  final List<Color> backgroundColors;

  @override
  Widget build(BuildContext context) {
    final styles = context.appTextStyles;
    final scaler = MediaQuery.textScalerOf(context);
    var minWidth =
        AppDisplayTokens.summaryMetricMinWidth *
        scaler.scale(AppTypography.fontSizeLgCompact) /
        AppTypography.fontSizeLgCompact;
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaler,
      maxLines: 1,
    );
    for (final item in items.where((item) => item.maxLines == 1)) {
      painter.text = TextSpan(text: item.value, style: styles.metricValue);
      painter.layout();
      minWidth = math.max(minWidth, painter.width);
    }
    painter.dispose();

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            ((constraints.maxWidth + AppSpacing.space12) /
                    (minWidth + AppSpacing.space12))
                .floor()
                .clamp(1, math.min(3, items.length))
                .toInt();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var start = 0; start < items.length; start += columns) ...[
              if (start > 0) const SizedBox(height: AppSpacing.space12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var index = 0; index < columns; index++) ...[
                    if (index > 0) const SizedBox(width: AppSpacing.space12),
                    Expanded(
                      child: start + index < items.length
                          ? _metric(context, items[start + index])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _metric(BuildContext context, SfSummaryItem item) {
    final value = Text(
      item.value,
      maxLines: item.maxLines,
      overflow: item.maxLines > 1 ? TextOverflow.ellipsis : TextOverflow.clip,
      style: context.appTextStyles.metricValue.copyWith(
        color: _readableColor(
          item.valueColor,
          backgroundColors,
          foreground ?? Theme.of(context).colorScheme.onSurface,
        ),
      ),
    );
    return SfMetric(
      label: item.label,
      size: SfMetricSize.small,
      style: SfMetricStyle(foregroundColor: foreground),
      value: item.maxLines > 1
          ? value
          : FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: value,
            ),
    );
  }
}

class _SupportingGrid extends StatelessWidget {
  const _SupportingGrid({
    required this.items,
    required this.foreground,
    required this.backgroundColors,
  });

  final List<SfSummaryItem> items;
  final Color? foreground;
  final List<Color> backgroundColors;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    final scaler = MediaQuery.textScalerOf(context);
    final minWidth =
        AppDisplayTokens.summarySupportingMinWidth *
        scaler.scale(AppTypography.fontSizeXs) /
        AppTypography.fontSizeXs;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            constraints.maxWidth >= minWidth * 2 + AppSpacing.space12 ? 2 : 1;
        final rows = <List<SfSummaryItem>>[];
        var current = <SfSummaryItem>[];
        var used = 0;
        for (final item in items) {
          final span = math.min(item.span, columns);
          if (used + span > columns) {
            rows.add(current);
            current = [];
            used = 0;
          }
          current.add(item);
          used += span;
          if (used == columns) {
            rows.add(current);
            current = [];
            used = 0;
          }
        }
        if (current.isNotEmpty) rows.add(current);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < rows.length; index++) ...[
              if (index > 0) const SizedBox(height: AppSpacing.space8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (
                    var itemIndex = 0;
                    itemIndex < rows[index].length;
                    itemIndex++
                  ) ...[
                    if (itemIndex > 0)
                      const SizedBox(width: AppSpacing.space12),
                    Expanded(
                      flex: math.min(rows[index][itemIndex].span, columns),
                      child: _supporting(
                        rows[index][itemIndex],
                        styles.listSupporting,
                        foreground ?? colors.onSurfaceVariant,
                        foreground ?? colors.onSurface,
                      ),
                    ),
                  ],
                  if (columns == 2 &&
                      rows[index].length == 1 &&
                      rows[index].first.span == 1) ...[
                    const SizedBox(width: AppSpacing.space12),
                    const Expanded(child: SizedBox.shrink()),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _supporting(
    SfSummaryItem item,
    TextStyle style,
    Color labelColor,
    Color valueColor,
  ) => Text.rich(
    TextSpan(
      children: [
        if (item.label.isNotEmpty)
          TextSpan(
            text: '${item.label} ',
            style: style.copyWith(color: labelColor),
          ),
        TextSpan(
          text: item.value,
          style: style.copyWith(
            color: _readableColor(
              item.valueColor,
              backgroundColors,
              valueColor,
            ),
          ),
        ),
      ],
    ),
    maxLines: item.maxLines,
    overflow: TextOverflow.ellipsis,
  );
}

// 让渐变两端沿同一方向远离前景色，避免浅色主题下退化为单色或白字对比不足。
List<Color> _accentColors(ColorScheme colors) {
  final target =
      colors.onPrimary.computeLuminance() > colors.primary.computeLuminance()
      ? Colors.black
      : Colors.white;
  const step = AppDisplayTokens.summaryGradientBlend;
  var start = colors.primary;
  for (
    var blend = step;
    blend < 1 && !_hasContrast(colors.onPrimary, start);
    blend += step
  ) {
    start = Color.lerp(colors.primary, target, blend)!;
  }
  return [start, Color.lerp(start, target, step)!];
}

bool _hasContrast(Color foreground, Color background) {
  final painted = Color.alphaBlend(foreground, background).computeLuminance();
  final surface = background.computeLuminance();
  return (math.max(painted, surface) + 0.05) /
          (math.min(painted, surface) + 0.05) >=
      AppAppearanceTokens.minContentContrast;
}

Color _readableColor(
  Color? candidate,
  List<Color> backgrounds,
  Color fallback,
) {
  if (candidate != null &&
      backgrounds.every((color) => _hasContrast(candidate, color))) {
    return candidate;
  }
  return fallback;
}
