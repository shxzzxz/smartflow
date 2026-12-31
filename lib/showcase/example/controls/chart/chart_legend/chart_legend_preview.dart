import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

import '../cartesian_chart/cartesian_chart_preview.dart';

const _markers = {
  SfChartLegendMarker.dot: '圆点',
  SfChartLegendMarker.square: '色块',
  SfChartLegendMarker.line: '实线',
  SfChartLegendMarker.dashed: '虚线',
  SfChartLegendMarker.dotted: '点线',
};

class ChartLegendPlayground extends StatefulWidget {
  const ChartLegendPlayground({super.key});
  @override
  State<ChartLegendPlayground> createState() => _ChartLegendPlaygroundState();
}

class _ChartLegendPlaygroundState extends State<ChartLegendPlayground> {
  var _direction = Axis.horizontal;
  var _marker = SfChartLegendMarker.line;
  final _hidden = <String>{};
  @override
  Widget build(BuildContext context) {
    final data = chartSample(context, count: 3);
    return ShowcasePlayground(
      preview: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.space4,
        children: [
          SfCartesianChart(
            key: const ValueKey('legend-chart'),
            data: SfCartesianChartData(
              axisPoints: data.axisPoints,
              series: data.series
                  .where((series) => !_hidden.contains(series.label))
                  .toList(),
            ),
            emptyMessage: '未选择数据系列',
          ),
          SfChartLegend(
            items: [
              for (final series in data.series)
                SfChartLegendItem(
                  key: ValueKey('legend-${series.label}'),
                  label: series.label,
                  color: series.color,
                  marker: _marker,
                  selected: !_hidden.contains(series.label),
                  onChanged: (show) => setState(() {
                    if (show) {
                      _hidden.remove(series.label);
                    } else {
                      _hidden.add(series.label);
                    }
                  }),
                ),
            ],
            direction: _direction,
          ),
        ],
      ),
      controls: [
        ShowcaseChoice(
          label: '标记',
          property: 'items.marker',
          value: _marker,
          options: _markers,
          onChanged: (v) => setState(() => _marker = v),
        ),
        ShowcaseChoice(
          label: '布局',
          property: 'direction',
          value: _direction,
          options: const {Axis.horizontal: '横向换行', Axis.vertical: '纵向排列'},
          onChanged: (v) => setState(() => _direction = v),
        ),
      ],
    );
  }
}

class ChartLegendPreview extends StatelessWidget {
  const ChartLegendPreview({super.key});
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppThemeExtension>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        SfCard(
          title: '标记样式',
          child: SfChartLegend(
            items: [
              for (final marker in _markers.entries)
                SfChartLegendItem(
                  label: marker.value,
                  color: colors.chart1,
                  marker: marker.key,
                ),
            ],
          ),
        ),
        SfCard(
          title: '纵向图例',
          child: SfChartLegend(
            direction: Axis.vertical,
            items: [
              SfChartLegendItem(label: '系列一', color: colors.chart1),
              SfChartLegendItem(label: '系列二', color: colors.chart2),
              SfChartLegendItem(
                label: '上期对比',
                color: colors.chart1,
                secondaryColor: colors.chart2,
                marker: SfChartLegendMarker.dashed,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
