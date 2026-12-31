import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

SfCartesianChartData chartSample(
  BuildContext context, {
  int count = 2,
  bool fill = false,
  bool horizontal = false,
}) {
  final colors = Theme.of(context).extension<AppThemeExtension>()!;
  const values = [
    [32, 48, 38, 63, 52, 78, 89],
    [18, 30, 27, 42, 31, 56, 45],
    [12, 24, 15, 19, 27, 21, 28],
  ];
  final palette = [colors.chart1, colors.chart2, colors.chart3];
  const labels = ['系列一', '系列二', '系列三'];
  const categories = ['交通', '餐饮', '购物', '娱乐', '居住', '学习', '运动'];
  return SfCartesianChartData(
    axisPoints: [
      for (var i = 0; i < values.first.length; i++)
        SfChartAxisPoint(
          x: i.toDouble(),
          label: horizontal ? categories[i] : '${i + 1}月',
        ),
    ],
    series: [
      for (var i = 0; i < count; i++)
        SfChartSeries(
          label: labels[i],
          color: palette[i],
          fillArea: fill,
          points: [
            for (final (x, y) in values[i].indexed)
              SfChartPoint(
                x: x.toDouble(),
                value: y.toDouble(),
                formattedValue: y.toString(),
              ),
          ],
        ),
    ],
  );
}

class CartesianChartPlayground extends StatefulWidget {
  const CartesianChartPlayground({super.key});
  @override
  State<CartesianChartPlayground> createState() =>
      _CartesianChartPlaygroundState();
}

class _CartesianChartPlaygroundState extends State<CartesianChartPlayground> {
  var _variant = SfCartesianChartVariant.line;
  var _count = 2;
  var _smooth = true;
  var _fill = true;
  var _stacked = false;
  var _direction = Axis.vertical;
  var _legend = true;
  var _expand = false;

  @override
  Widget build(BuildContext context) {
    final line = _variant == SfCartesianChartVariant.line;
    final horizontal = !line && _direction == Axis.horizontal;
    return ShowcasePlayground(
      preview: SfCartesianChart(
        key: const ValueKey('playground-cartesian'),
        data: chartSample(
          context,
          count: _count,
          fill: _fill && line,
          horizontal: horizontal,
        ),
        variant: _variant,
        smooth: _smooth,
        stacked: !line && _stacked && _count > 1,
        direction: horizontal ? Axis.horizontal : Axis.vertical,
        showLegend: _legend,
        maxAxisLabels: horizontal ? 7 : 4,
        fullscreenTitle: _expand ? '趋势' : null,
      ),
      controls: [
        ShowcaseChoice(
          label: '图形',
          property: 'variant',
          controlKey: const ValueKey('chart-variant'),
          value: _variant,
          options: const {
            SfCartesianChartVariant.line: '折线图',
            SfCartesianChartVariant.bar: '柱状图',
          },
          onChanged: (v) => setState(() => _variant = v),
        ),
        ShowcaseChoice(
          label: '数据系列',
          property: 'data.series',
          value: _count,
          options: const {0: '空数据', 1: '单系列', 2: '双系列', 3: '三系列'},
          onChanged: (v) => setState(() => _count = v),
        ),
        if (_count > 0) ...[
          if (line) ...[
            ShowcaseToggle(
              label: '平滑曲线',
              property: 'smooth',
              value: _smooth,
              onChanged: (v) => setState(() => _smooth = v),
            ),
            ShowcaseToggle(
              label: '面积填充',
              property: 'data.series.fillArea',
              value: _fill,
              onChanged: (v) => setState(() => _fill = v),
            ),
          ] else ...[
            ShowcaseChoice(
              label: '方向',
              property: 'direction',
              value: _direction,
              options: const {Axis.vertical: '垂直', Axis.horizontal: '水平'},
              onChanged: (v) => setState(() => _direction = v),
            ),
            if (_count > 1)
              ShowcaseToggle(
                label: '堆叠',
                property: 'stacked',
                value: _stacked,
                onChanged: (v) => setState(() => _stacked = v),
              ),
          ],
          ShowcaseToggle(
            label: '显示图例',
            property: 'showLegend',
            value: _legend,
            onChanged: (v) => setState(() => _legend = v),
          ),
          ShowcaseToggle(
            label: '横屏放大',
            property: 'fullscreenTitle',
            value: _expand,
            onChanged: (v) => setState(() => _expand = v),
          ),
        ],
      ],
    );
  }
}

class CartesianChartPreview extends StatelessWidget {
  const CartesianChartPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final data = chartSample(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        SfCard(
          title: '折线图',
          child: SfCartesianChart(data: data, smooth: false, showLegend: true),
        ),
        SfCard(
          title: '面积图',
          child: SfCartesianChart(
            data: chartSample(context, count: 1, fill: true),
            showLegend: true,
            fullscreenTitle: '面积图',
          ),
        ),
        SfCard(
          title: '分组柱状图',
          child: SfCartesianChart(
            data: data,
            variant: SfCartesianChartVariant.bar,
            showLegend: true,
          ),
        ),
        SfCard(
          title: '堆叠柱状图',
          child: SfCartesianChart(
            data: data,
            variant: SfCartesianChartVariant.bar,
            stacked: true,
            showLegend: true,
          ),
        ),
        SfCard(
          title: '水平条形图',
          child: SfCartesianChart(
            data: chartSample(context, count: 1, horizontal: true),
            variant: SfCartesianChartVariant.bar,
            direction: Axis.horizontal,
            maxAxisLabels: 7,
          ),
        ),
      ],
    );
  }
}
