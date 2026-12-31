import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../../token/chart.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../display/metric/sf_metric.dart';
import '../../feedback/state_view/sf_state_view.dart';
import '../chart_legend/sf_chart_legend.dart';

enum SfCircularChartVariant { pie, donut }

@immutable
class SfChartSlice {
  const SfChartSlice({
    required this.label,
    required this.value,
    required this.formattedValue,
    required this.color,
    this.id,
  });

  /// 同名扇区使用不同的稳定标识，以便数据刷新和排序时保留选中项。
  final Object? id;
  final String label;
  final double value;
  final String formattedValue;
  final Color color;
  Object get _identity => id ?? label;
  bool get _isVisible => value.isFinite && value > 0;
}

/// 只绘制有限的正值。环形图选中扇区后在中心显示明细，饼图在下方显示。
class SfCircularChart extends StatefulWidget {
  const SfCircularChart({
    required this.slices,
    super.key,
    this.variant = SfCircularChartVariant.donut,
    this.center,
    this.height = SfChartGeometry.donutPlotHeight,
    this.ringWidth,
    this.gap = SfChartGeometry.sliceGap,
    this.cornerRadius = SfChartGeometry.sliceCornerRadius,
    this.startAngle = -90,
    this.showLegend = false,
    this.interactive = true,
    this.onSelectionChanged,
    this.emptyMessage = '暂无图表数据',
    this.empty,
  }) : assert(height > 0),
       assert(ringWidth == null || ringWidth > 0),
       assert(gap >= 0),
       assert(cornerRadius >= 0);

  final List<SfChartSlice> slices;
  final SfCircularChartVariant variant;
  final Widget? center, empty;
  final double height;
  final double? ringWidth;
  final double gap, cornerRadius;

  /// 起始角度以正右方为 0°，顺时针增加。
  final double startAngle;
  final bool showLegend, interactive;
  final ValueChanged<SfChartSlice?>? onSelectionChanged;
  final String emptyMessage;

  @override
  State<SfCircularChart> createState() => _SfCircularChartState();
}

class _SfCircularChartState extends State<SfCircularChart> {
  Object? _selected;

  @override
  void didUpdateWidget(SfCircularChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.interactive ||
        !widget.slices.any((s) => s._identity == _selected && s._isVisible)) {
      _selected = null;
    }
  }

  void _toggle(SfChartSlice? slice) {
    final next = slice?._identity == _selected ? null : slice;
    if (next?._identity == _selected) return;
    setState(() => _selected = next?._identity);
    widget.onSelectionChanged?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final slices = widget.slices.where((s) => s._isVisible).toList();
    if (slices.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child:
              widget.empty ??
              SfStateView.empty(
                message: widget.emptyMessage,
                size: SfStateViewSize.small,
              ),
        ),
      );
    }
    final selected = slices.where((s) => s._identity == _selected).firstOrNull;
    final donut = widget.variant == SfCircularChartVariant.donut;
    final reduced = MediaQuery.disableAnimationsOf(context);
    final summary = selected == null
        ? widget.center
        : SfMetric(
            label: selected.label,
            value: Text(selected.formattedValue, maxLines: 1),
            size: SfMetricSize.small,
            alignment: CrossAxisAlignment.center,
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: widget.height,
          child: LayoutBuilder(
            builder: (context, box) {
              final size = math.min(box.maxWidth, box.maxHeight);
              final bump = widget.interactive
                  ? math.min(SfChartGeometry.selectedSliceBump, size / 16)
                  : 0.0;
              final radius = size / 2 - bump;
              final width = donut
                  ? math.min(
                      widget.ringWidth ??
                          radius * SfChartGeometry.donutWidthRatio,
                      radius,
                    )
                  : radius;
              final hole = radius - width;
              return Center(
                child: SizedBox.square(
                  dimension: size,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: _plot(
                          slices,
                          selected,
                          width,
                          hole,
                          bump,
                          reduced,
                        ),
                      ),
                      if (hole > 0)
                        IgnorePointer(
                          child: SizedBox.square(
                            dimension: hole * SfChartGeometry.centerInsetRatio,
                            child: AnimatedSwitcher(
                              key: ValueKey(reduced),
                              duration: reduced
                                  ? Duration.zero
                                  : AppMotion.durationStandard,
                              switchInCurve: AppMotion.chartDecelerate,
                              child: summary == null
                                  ? null
                                  : FittedBox(
                                      key: ValueKey(_selected),
                                      fit: BoxFit.scaleDown,
                                      child: summary,
                                    ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        if (!donut && selected != null)
          Text(
            '${selected.label}  ${selected.formattedValue}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        if (widget.showLegend) ...[
          const SizedBox(height: AppSpacing.space4),
          SfChartLegend(
            items: [
              for (final slice in slices)
                SfChartLegendItem(
                  key: ValueKey(slice._identity),
                  label: slice.label,
                  color: slice.color,
                  selected: selected == null || selected == slice,
                  onChanged: widget.interactive ? (_) => _toggle(slice) : null,
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _plot(
    List<SfChartSlice> slices,
    SfChartSlice? selected,
    double width,
    double hole,
    double bump,
    bool reduced,
  ) {
    final single = slices.length == 1;
    return Semantics(
      label: slices.map((s) => '${s.label} ${s.formattedValue}').join('，'),
      child: PieChart(
        key: ValueKey(reduced),
        duration: reduced ? Duration.zero : AppMotion.chartUpdate,
        curve: AppMotion.chartDecelerate,
        PieChartData(
          centerSpaceRadius: hole,
          sectionsSpace: single ? 0 : widget.gap,
          startDegreeOffset: widget.startAngle,
          pieTouchData: PieTouchData(
            enabled: widget.interactive,
            touchCallback: (event, response) {
              if (!widget.interactive || event is! FlTapUpEvent) return;
              final index = response?.touchedSection?.touchedSectionIndex ?? -1;
              _toggle(
                index >= 0 && index < slices.length ? slices[index] : null,
              );
            },
          ),
          sections: [
            for (final slice in slices)
              PieChartSectionData(
                value: slice.value,
                color: selected == null || selected == slice
                    ? slice.color
                    : slice.color.withValues(
                        alpha:
                            slice.color.a * SfChartGeometry.dimmedSliceOpacity,
                      ),
                radius: width + (selected == slice ? bump : 0),
                cornerRadius: single
                    ? 0
                    : math.min(width / 2, widget.cornerRadius),
                showTitle: false,
              ),
          ],
        ),
      ),
    );
  }
}
