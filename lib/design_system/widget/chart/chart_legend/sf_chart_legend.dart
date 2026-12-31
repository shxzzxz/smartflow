import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../theme/app_text_styles.dart';
import '../../../token/chart.dart';
import '../../../token/motion.dart';
import '../../../token/radius.dart';
import '../../../token/spacing.dart';

enum SfChartLegendMarker { square, dot, line, dashed, dotted }

@immutable
class SfChartLegendItem {
  const SfChartLegendItem({
    required this.label,
    required this.color,
    this.key,
    this.marker = SfChartLegendMarker.dot,
    this.secondaryColor,
    this.selected = true,
    this.onChanged,
  });

  final Key? key;
  final String label;
  final Color color;
  final SfChartLegendMarker marker;

  /// 对比图可用两条异色线表示同时控制多个系列的开关。
  final Color? secondaryColor;
  final bool selected;
  final ValueChanged<bool>? onChanged;
}

/// 横排空间不足时自动换行，竖排始终按项排列。
class SfChartLegend extends StatelessWidget {
  const SfChartLegend({
    required this.items,
    this.direction = Axis.horizontal,
    super.key,
  });

  final List<SfChartLegendItem> items;
  final Axis direction;

  @override
  Widget build(BuildContext context) {
    final children = [
      for (final item in items) _LegendEntry(key: item.key, item: item),
    ];
    if (direction == Axis.vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      );
    }
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.space8,
      runSpacing: AppSpacing.space4,
      children: children,
    );
  }
}

class _LegendEntry extends StatelessWidget {
  const _LegendEntry({required this.item, super.key});
  final SfChartLegendItem item;

  @override
  Widget build(BuildContext context) {
    final action = item.onChanged;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.durationStandard;
    final colors = Theme.of(context).colorScheme;
    final marker = item.marker;
    final isLine =
        marker != SfChartLegendMarker.square &&
        marker != SfChartLegendMarker.dot;
    final body = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: SfChartGeometry.legendItemHeight,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedOpacity(
              duration: duration,
              opacity: item.selected
                  ? 1
                  : SfChartGeometry.hiddenLegendMarkerOpacity,
              child: AnimatedScale(
                duration: duration,
                curve: AppMotion.listRelease,
                scale: item.selected ? 1 : .85,
                child: isLine
                    ? CustomPaint(
                        size: const Size(
                          SfChartGeometry.legendMarkerWidth,
                          SfChartGeometry.legendMarkerSize,
                        ),
                        painter: _LineMarker(
                          item.color,
                          item.secondaryColor,
                          marker,
                        ),
                      )
                    : Container(
                        width: SfChartGeometry.legendMarkerSize,
                        height: SfChartGeometry.legendMarkerSize,
                        decoration: BoxDecoration(
                          color: item.color,
                          shape: marker == SfChartLegendMarker.dot
                              ? BoxShape.circle
                              : BoxShape.rectangle,
                          borderRadius: marker == SfChartLegendMarker.square
                              ? BorderRadius.circular(AppRadius.radiusSm)
                              : null,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: AppSpacing.space6),
            Flexible(
              child: AnimatedDefaultTextStyle(
                duration: duration,
                style: context.appTextStyles.listSupporting.copyWith(
                  color: item.selected
                      ? colors.onSurface
                      : colors.onSurfaceVariant.withValues(
                          alpha: SfChartGeometry.hiddenLegendLabelOpacity,
                        ),
                  decoration: item.selected ? null : TextDecoration.lineThrough,
                ),
                child: Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (action == null) return body;
    return Semantics(
      button: true,
      selected: item.selected,
      child: InkWell(
        onTap: () => action(!item.selected),
        borderRadius: BorderRadius.circular(AppRadius.radiusSm),
        child: body,
      ),
    );
  }
}

class _LineMarker extends CustomPainter {
  const _LineMarker(this.color, this.secondary, this.marker);
  final Color color;
  final Color? secondary;
  final SfChartLegendMarker marker;

  @override
  void paint(Canvas canvas, Size size) {
    final pattern = switch (marker) {
      SfChartLegendMarker.dashed => SfChartGeometry.dashedLinePattern,
      SfChartLegendMarker.dotted => SfChartGeometry.dottedLinePattern,
      _ => null,
    };
    void draw(Color stroke, double y) {
      final paint = Paint()
        ..strokeWidth = secondary == null
            ? SfChartGeometry.lineWidth
            : SfChartGeometry.lineWidth / 2
        ..strokeCap = StrokeCap.round
        ..color = stroke;
      if (pattern == null) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
        return;
      }
      for (var x = 0.0; x < size.width; x += pattern.first + pattern.last) {
        canvas.drawLine(
          Offset(x, y),
          Offset(math.min(x + pattern.first, size.width), y),
          paint,
        );
      }
    }

    draw(color, size.height / (secondary == null ? 2 : 4));
    if (secondary case final second?) draw(second, size.height * .75);
  }

  @override
  bool shouldRepaint(_LineMarker old) =>
      old.color != color || old.secondary != secondary || old.marker != marker;
}
