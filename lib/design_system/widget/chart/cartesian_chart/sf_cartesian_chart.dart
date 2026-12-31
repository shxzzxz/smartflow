import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../token/chart.dart';
import '../../../token/motion.dart';
import '../../../token/radius.dart';
import '../../../token/spacing.dart';
import '../../action/button/sf_button_style.dart';
import '../../action/icon_button/sf_icon_button.dart';
import '../../feedback/state_view/sf_state_view.dart';
import '../../layout/scaffold/sf_scaffold.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../chart_legend/sf_chart_legend.dart';
import 'sf_chart_scale.dart';

part 'chart_fullscreen.dart';

enum SfCartesianChartVariant { line, bar }

class SfChartAxisPoint {
  const SfChartAxisPoint({
    required this.x,
    required this.label,
    this.showOnAxis = true,
    this.tooltipLabel,
  });

  final double x;
  final String label;
  final bool showOnAxis;
  final String? tooltipLabel;
}

class SfChartPoint {
  const SfChartPoint({
    required this.x,
    required this.value,
    required this.formattedValue,
  });

  final double x;
  final double value;
  final String formattedValue;
}

enum SfChartLineStyle {
  solid(null, SfChartLegendMarker.line),
  dashed(SfChartGeometry.dashedLinePattern, SfChartLegendMarker.dashed),
  dotted(SfChartGeometry.dottedLinePattern, SfChartLegendMarker.dotted);

  const SfChartLineStyle(this._pattern, this.marker);
  final List<int>? _pattern;
  final SfChartLegendMarker marker;
}

class SfChartSeries {
  const SfChartSeries({
    required this.label,
    required this.color,
    required this.points,
    this.fillArea = false,
    this.lineStyle = SfChartLineStyle.solid,
    this.id,
  });

  final String label;
  final Color color;
  final List<SfChartPoint> points;
  final bool fillArea;
  final SfChartLineStyle lineStyle;

  /// 同名系列需提供不同的稳定标识。
  final Object? id;
  Object get _identity => id ?? label;
}

class SfCartesianChartData {
  const SfCartesianChartData({required this.axisPoints, required this.series});

  final List<SfChartAxisPoint> axisPoints;
  final List<SfChartSeries> series;

  bool get isEmpty =>
      axisPoints.isEmpty ||
      series.isEmpty ||
      series.every((item) => item.points.isEmpty);
}

class SfCartesianChart extends StatefulWidget {
  const SfCartesianChart({
    required this.data,
    this.variant = SfCartesianChartVariant.line,
    this.smooth = true,
    this.stacked = false,
    this.direction = Axis.vertical,
    this.fullscreenTitle,
    this.fullscreenBuilder,
    super.key,
    this.height = SfChartGeometry.primaryPlotHeight,
    this.maxAxisLabels = SfChartGeometry.defaultAxisLabelLimit,
    this.includeZero = false,
    this.showLegend = false,
    this.showSeriesLabelInTooltip = true,
    this.emptyMessage = '暂无图表数据',
    this.empty,
  }) : assert(maxAxisLabels > 0),
       assert(height > 0);

  final SfCartesianChartData data;
  final SfCartesianChartVariant variant;

  /// 折线插值，填充与线型由各系列独立指定。
  final bool smooth;

  /// 柱状图沿 [direction] 延伸，多系列默认并列。
  final bool stacked;
  final Axis direction;

  /// 设置后显示放大操作。需要按宽度重新聚合时，传入上层图表的构建方法。
  final String? fullscreenTitle;
  final WidgetBuilder? fullscreenBuilder;
  final double height;
  final int maxAxisLabels;

  /// 折线数值轴是否包含零，柱状图始终从零开始。
  final bool includeZero;
  final bool showLegend;
  final bool showSeriesLabelInTooltip;
  final String emptyMessage;
  final Widget? empty;

  @override
  State<SfCartesianChart> createState() => _SfCartesianChartState();
}

class _SfCartesianChartState extends State<SfCartesianChart> {
  late final Set<Object> _hidden = {
    ...?context
        .findAncestorWidgetOfExactType<_FullscreenChart>()
        ?.initiallyHiddenSeries,
  };

  @override
  void didUpdateWidget(covariant SfCartesianChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.showLegend) {
      _hidden.clear();
    } else if (widget.data != oldWidget.data) {
      _hidden.retainAll(widget.data.series.map((series) => series._identity));
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final fullscreen =
        context.findAncestorWidgetOfExactType<_FullscreenChart>() != null;
    final visible = SfCartesianChartData(
      axisPoints: data.axisPoints,
      series: [
        for (final series in data.series)
          if (!_hidden.contains(series._identity) && series.points.isNotEmpty)
            series,
      ],
    );
    final plot = visible.isEmpty
        ? Center(
            child: data.isEmpty && widget.empty != null
                ? widget.empty
                : SfStateView.empty(
                    message: data.isEmpty ? widget.emptyMessage : '未选择数据系列',
                    size: SfStateViewSize.small,
                  ),
          )
        : switch (widget.variant) {
            SfCartesianChartVariant.line => _buildLineChart(context, visible),
            SfCartesianChartVariant.bar => _buildBarChart(context, visible),
          };
    final animated = AnimatedSwitcher(
      key: ValueKey(MediaQuery.disableAnimationsOf(context)),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppMotion.durationStandard,
      switchInCurve: AppMotion.chartDecelerate,
      switchOutCurve: AppMotion.overlayExit,
      child: KeyedSubtree(
        key: ValueKey((
          widget.variant,
          widget.direction,
          widget.stacked,
          visible.isEmpty,
        )),
        child: plot,
      ),
    );
    final title = fullscreen ? null : widget.fullscreenTitle;
    final hasLegend = widget.showLegend && !data.isEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (fullscreen)
          Expanded(child: animated)
        else
          SizedBox(height: widget.height, child: animated),
        if (hasLegend || title != null) ...[
          if (title == null) const SizedBox(height: AppSpacing.space4),
          Row(
            children: [
              if (hasLegend) Expanded(child: _legend(data)) else const Spacer(),
              if (title != null) _fullscreenAction(title),
            ],
          ),
        ],
      ],
    );
  }

  Widget _fullscreenAction(String title) => SizedBox.square(
    key: ValueKey('chart-expand-$title'),
    dimension: SfChartGeometry.expandButtonHitSize,
    child: SfIconButton(
      icon: const Icon(
        Icons.fullscreen_rounded,
        size: SfChartGeometry.expandIconSize,
      ),
      tooltip: '横屏查看$title',
      style: const SfButtonStyle.tonal(
        size: SfButtonSize.small,
        material: SfSurfaceFinish.glass,
        constraints: BoxConstraints.tightFor(
          width: SfChartGeometry.expandButtonVisualSize,
          height: SfChartGeometry.expandButtonVisualSize,
        ),
      ),
      onPressed: () {
        final chart = widget;
        showSfChartFullscreen(
          context,
          builder: chart.fullscreenBuilder ?? (_) => chart,
          initiallyHiddenSeries: Set.of(_hidden),
        );
      },
    ),
  );

  Widget _legend(SfCartesianChartData data) => SfChartLegend(
    items: [
      for (final series in data.series)
        SfChartLegendItem(
          key: series.id == null
              ? ValueKey('chart-legend-${series.label}')
              : ValueKey(series.id),
          label: series.label,
          color: series.color,
          marker: widget.variant == SfCartesianChartVariant.bar
              ? SfChartLegendMarker.square
              : series.lineStyle.marker,
          selected: !_hidden.contains(series._identity),
          onChanged: (show) => setState(() {
            if (show) {
              _hidden.remove(series._identity);
            } else {
              _hidden.add(series._identity);
            }
          }),
        ),
    ],
  );

  Widget _buildLineChart(BuildContext context, SfCartesianChartData data) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final colors = Theme.of(context).colorScheme;
        final scale = _scale(data);
        return LineChart(
          key: ValueKey(MediaQuery.disableAnimationsOf(context)),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.chartUpdate,
          curve: AppMotion.chartDecelerate,
          LineChartData(
            minX: data.axisPoints.first.x,
            maxX: math.max(data.axisPoints.first.x + 1, data.axisPoints.last.x),
            minY: scale.min,
            maxY: scale.max,
            borderData: FlBorderData(show: false),
            gridData: _gridData(context, scale),
            titlesData: _titlesData(context, scale, data: data),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => colors.inverseSurface,
                getTooltipItems: (spots) =>
                    _lineTooltipItems(context, spots, data),
              ),
            ),
            lineBarsData: [
              for (final series in data.series)
                LineChartBarData(
                  spots: [
                    for (final point in series.points)
                      FlSpot(point.x, point.value),
                  ],
                  color: series.color,
                  barWidth: SfChartGeometry.lineWidth,
                  dashArray: series.lineStyle._pattern,
                  isStrokeCapRound: true,
                  isCurved: widget.smooth && series.points.length > 2,
                  preventCurveOverShooting: true,
                  dotData: FlDotData(
                    show: _showLineDots(
                      constraints.maxWidth,
                      series.points.length,
                    ),
                    getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                      radius: SfChartGeometry.lineDotRadius,
                      color: series.color,
                      strokeWidth: SfChartGeometry.lineDotStrokeWidth,
                      strokeColor: colors.surfaceContainerLowest,
                    ),
                  ),
                  belowBarData: BarAreaData(
                    show: series.fillArea,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        series.color.withValues(
                          alpha: SfChartGeometry.areaFillOpacity,
                        ),
                        series.color.withValues(
                          alpha: SfChartGeometry.areaFadeOpacity,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBarChart(BuildContext context, SfCartesianChartData data) {
    if (data.series.any(
      (series) => series.points.length != data.axisPoints.length,
    )) {
      throw ArgumentError(
        'Bar chart series must contain one point for every axis point.',
      );
    }
    final colors = Theme.of(context).colorScheme;
    final horizontal = widget.direction == Axis.horizontal;
    final stacked = widget.stacked;
    return LayoutBuilder(
      builder: (context, constraints) {
        final groups = <BarChartGroupData>[];
        final count = data.axisPoints.length;
        final extent = horizontal
            ? constraints.maxHeight
            : constraints.maxWidth;
        final slots = stacked ? 1 : data.series.length;
        final groupWidth =
            math.max(0.0, extent - SfChartGeometry.leftAxisReservedWidth) /
            count;
        final gap = math.min(
          SfChartGeometry.groupedBarGap,
          groupWidth / (slots * 2),
        );
        final barWidth = (groupWidth * SfChartGeometry.barWidthRatio / slots)
            .clamp(SfChartGeometry.barWidthMin, SfChartGeometry.barWidthMax);
        for (var index = 0; index < count; index++) {
          groups.add(
            BarChartGroupData(
              x: index,
              barsSpace: gap,
              groupVertically: stacked,
              barRods: stacked
                  ? _stackedRods(data.series, index, barWidth)
                  : [
                      for (final series in data.series)
                        BarChartRodData(
                          toY: series.points[index].value,
                          gradient: _barGradient(
                            series.color,
                            series.points[index].value,
                          ),
                          width: barWidth,
                          borderRadius: _barRadius(series.points[index].value),
                        ),
                    ],
            ),
          );
        }
        final scale = SfChartScale.fromValues([
          for (final group in groups)
            for (final rod in group.barRods) rod.toY,
        ], includeZero: true);
        return BarChart(
          key: ValueKey(MediaQuery.disableAnimationsOf(context)),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.chartUpdate,
          curve: AppMotion.chartDecelerate,
          BarChartData(
            minY: scale.min,
            maxY: scale.max,
            baselineY: 0,
            rotationQuarterTurns: horizontal ? 1 : 0,
            alignment: BarChartAlignment.spaceAround,
            borderData: FlBorderData(show: false),
            gridData: _gridData(context, scale),
            titlesData: _titlesData(
              context,
              scale,
              data: data,
              useAxisIndex: true,
              horizontal: horizontal,
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipColor: (_) => colors.inverseSurface,
                getTooltipItem: (group, groupIndex, rod, rodIndex) {
                  if (group.x >= count) return null;
                  final axis = data.axisPoints[group.x];
                  return _barTooltipItem(
                    context,
                    data: data,
                    axisLabel: axis.tooltipLabel ?? axis.label,
                    pointIndex: group.x,
                  );
                },
              ),
            ),
            barGroups: groups,
          ),
        );
      },
    );
  }

  // 正负值分别从零线累加，避免相互抵消或截断纵轴。
  List<BarChartRodData> _stackedRods(
    List<SfChartSeries> series,
    int index,
    double width,
  ) {
    final positive = <BarChartRodStackItem>[];
    final negative = <BarChartRodStackItem>[];
    for (final item in series) {
      final value = item.points[index].value;
      if (value == 0) continue;
      final stack = value > 0 ? positive : negative;
      final start = stack.isEmpty ? 0.0 : stack.last.toY;
      stack.add(BarChartRodStackItem(start, start + value, item.color));
    }
    return [
      for (final stack in [positive, negative])
        if (stack.isNotEmpty)
          BarChartRodData(
            toY: stack.last.toY,
            width: width,
            color: Colors.transparent,
            borderRadius: _barRadius(stack.last.toY),
            rodStackItems: stack,
          ),
      if (positive.isEmpty && negative.isEmpty)
        BarChartRodData(toY: 0, width: width, color: Colors.transparent),
    ];
  }

  LinearGradient _barGradient(Color color, double value) => LinearGradient(
    begin: value >= 0 ? Alignment.topCenter : Alignment.bottomCenter,
    end: value >= 0 ? Alignment.bottomCenter : Alignment.topCenter,
    colors: [
      color,
      color.withValues(alpha: color.a * SfChartGeometry.barEndOpacity),
    ],
  );

  SfChartScale _scale(SfCartesianChartData data) {
    return SfChartScale.fromValues([
      for (final series in data.series)
        for (final point in series.points) point.value,
    ], includeZero: widget.includeZero);
  }

  List<LineTooltipItem> _lineTooltipItems(
    BuildContext context,
    List<LineBarSpot> spots,
    SfCartesianChartData data,
  ) {
    final colors = Theme.of(context).colorScheme;
    return [
      for (var index = 0; index < spots.length; index++)
        _lineTooltipItem(
          colors,
          data: data,
          spot: spots[index],
          showAxisLabel: index == 0,
        ),
    ];
  }

  LineTooltipItem _lineTooltipItem(
    ColorScheme colors, {
    required SfCartesianChartData data,
    required LineBarSpot spot,
    required bool showAxisLabel,
  }) {
    final series = data.series[spot.barIndex];
    final point = series.points[spot.spotIndex];
    final axisLabel = _axisLabelForX(data, point.x);
    final seriesLabel = widget.showSeriesLabelInTooltip
        ? '${series.label} '
        : '';
    return LineTooltipItem(
      showAxisLabel ? '$axisLabel\n' : '',
      TextStyle(color: colors.onInverseSurface),
      textAlign: TextAlign.left,
      children: [
        if (widget.showSeriesLabelInTooltip)
          TextSpan(
            text: '● ',
            style: TextStyle(color: series.color),
          ),
        TextSpan(text: '$seriesLabel${point.formattedValue}'),
      ],
    );
  }

  BarTooltipItem _barTooltipItem(
    BuildContext context, {
    required SfCartesianChartData data,
    required String axisLabel,
    required int pointIndex,
  }) {
    final colors = Theme.of(context).colorScheme;
    return BarTooltipItem(
      '$axisLabel\n',
      TextStyle(color: colors.onInverseSurface),
      textAlign: TextAlign.left,
      children: [
        for (var index = 0; index < data.series.length; index++) ...[
          if (widget.showSeriesLabelInTooltip)
            TextSpan(
              text: '● ',
              style: TextStyle(color: data.series[index].color),
            ),
          TextSpan(
            text:
                '${widget.showSeriesLabelInTooltip ? '${data.series[index].label} ' : ''}'
                '${data.series[index].points[pointIndex].formattedValue}'
                '${index == data.series.length - 1 ? '' : '\n'}',
          ),
        ],
      ],
    );
  }

  String _axisLabelForX(SfCartesianChartData data, double x) {
    for (final axisPoint in data.axisPoints) {
      if ((axisPoint.x - x).abs() < .0001) {
        return axisPoint.tooltipLabel ?? axisPoint.label;
      }
    }
    return '';
  }

  FlGridData _gridData(BuildContext context, SfChartScale scale) {
    final colors = Theme.of(context).colorScheme;
    return FlGridData(
      drawVerticalLine: false,
      horizontalInterval: scale.interval,
      getDrawingHorizontalLine: (value) => FlLine(
        color: colors.outlineVariant.withValues(
          alpha: value == 0 && scale.min < 0
              ? SfChartGeometry.zeroLineOpacity
              : SfChartGeometry.gridLineOpacity,
        ),
        dashArray: value == 0 ? null : SfChartGeometry.dottedLinePattern,
        strokeWidth: SfChartGeometry.gridLineWidth,
      ),
    );
  }

  FlTitlesData _titlesData(
    BuildContext context,
    SfChartScale scale, {
    required SfCartesianChartData data,
    bool useAxisIndex = false,
    bool horizontal = false,
  }) {
    final visibleAxisIndexes = [
      for (var index = 0; index < data.axisPoints.length; index++)
        if (data.axisPoints[index].showOnAxis) index,
    ];
    final labelInterval = math.max(
      1,
      (visibleAxisIndexes.length / widget.maxAxisLabels).ceil(),
    );
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final leftAxisReservedWidth = _leftAxisReservedWidth(context, scale, style);
    final bottomAxisReservedSize = _bottomAxisReservedSize(
      context,
      data,
      style,
    );
    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: horizontal
              ? bottomAxisReservedSize
              : leftAxisReservedWidth,
          interval: scale.interval,
          getTitlesWidget: (value, meta) => SideTitleWidget(
            meta: meta,
            space: AppSpacing.space6,
            fitInside: horizontal
                ? SideTitleFitInsideData.fromTitleMeta(
                    meta,
                    distanceFromEdge: AppSpacing.space2,
                  )
                : SideTitleFitInsideData.disable(),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(sfChartAxisLabel(value), style: style, maxLines: 1),
            ),
          ),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: horizontal
              ? SfChartGeometry.leftAxisReservedWidth
              : bottomAxisReservedSize,
          interval: 1,
          minIncluded: true,
          maxIncluded: true,
          getTitlesWidget: (value, meta) {
            final index = useAxisIndex
                ? value.round()
                : data.axisPoints.indexWhere(
                    (point) => (point.x - value).abs() < .0001,
                  );
            if (index < 0 || index >= data.axisPoints.length) {
              return const SizedBox.shrink();
            }
            final visibleIndex = visibleAxisIndexes.indexOf(index);
            if (visibleIndex < 0) return const SizedBox.shrink();
            final lastVisibleIndex = visibleAxisIndexes.length - 1;
            final show =
                visibleIndex == 0 ||
                visibleIndex == lastVisibleIndex ||
                (visibleIndex % labelInterval == 0 &&
                    lastVisibleIndex - visibleIndex >= labelInterval);
            if (!show) return const SizedBox.shrink();
            return SideTitleWidget(
              meta: meta,
              space: AppSpacing.space8,
              fitInside: SideTitleFitInsideData.fromTitleMeta(
                meta,
                distanceFromEdge: AppSpacing.space2,
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  data.axisPoints[index].label,
                  style: style,
                  maxLines: 1,
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  double _leftAxisReservedWidth(
    BuildContext context,
    SfChartScale scale,
    TextStyle? style,
  ) {
    final tickCount = ((scale.max - scale.min) / scale.interval).round();
    var widestLabel = 0.0;
    for (var index = 0; index <= tickCount; index++) {
      final painter = TextPainter(
        text: TextSpan(
          text: sfChartAxisLabel(scale.min + scale.interval * index),
          style: style,
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      widestLabel = math.max(widestLabel, painter.width);
      painter.dispose();
    }
    return (widestLabel + SfChartGeometry.leftAxisLabelGap).clamp(
      SfChartGeometry.leftAxisMinReservedWidth,
      SfChartGeometry.leftAxisReservedWidth,
    );
  }

  double _bottomAxisReservedSize(
    BuildContext context,
    SfCartesianChartData data,
    TextStyle? style,
  ) {
    var tallestLabel = 0.0;
    for (final axisPoint in data.axisPoints) {
      if (!axisPoint.showOnAxis) continue;
      final painter = TextPainter(
        text: TextSpan(text: axisPoint.label, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      tallestLabel = math.max(tallestLabel, painter.height);
      painter.dispose();
    }
    return (tallestLabel + AppSpacing.space8).clamp(
      SfChartGeometry.bottomAxisBaseReservedHeight,
      AppSpacing.space48,
    );
  }
}

bool _showLineDots(double availableWidth, int pointCount) {
  if (pointCount <= 1) return pointCount == 1;
  if (!availableWidth.isFinite) return pointCount <= 12;
  return availableWidth / (pointCount - 1) >= SfChartGeometry.lineDotMinSpacing;
}

BorderRadius _barRadius(double value) => value < 0
    ? const BorderRadius.vertical(bottom: Radius.circular(AppRadius.radiusSm))
    : const BorderRadius.vertical(top: Radius.circular(AppRadius.radiusSm));
