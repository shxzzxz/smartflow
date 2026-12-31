import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_theme_extension.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class CircularChartPlayground extends StatefulWidget {
  const CircularChartPlayground({super.key});
  @override
  State<CircularChartPlayground> createState() =>
      _CircularChartPlaygroundState();
}

class _CircularChartPlaygroundState extends State<CircularChartPlayground> {
  var _variant = SfCircularChartVariant.donut;
  var _count = 3;
  var _ringWidth = 26.0;
  var _gap = 3.0;
  var _corners = 4.0;
  var _legend = true;
  var _interactive = true;
  @override
  Widget build(BuildContext context) {
    final slices = _slices(context, _count);
    final total = slices.fold(0.0, (sum, slice) => sum + slice.value);
    return ShowcasePlayground(
      preview: SfCircularChart(
        key: const ValueKey('playground-circular'),
        slices: slices,
        variant: _variant,
        ringWidth: _ringWidth,
        gap: _gap,
        cornerRadius: _corners,
        showLegend: _legend,
        interactive: _interactive,
        center: SfMetric(
          label: '合计',
          value: Text(total.toStringAsFixed(2)),
          size: SfMetricSize.small,
          alignment: CrossAxisAlignment.center,
        ),
      ),
      controls: [
        ShowcaseChoice(
          label: '图形',
          property: 'variant',
          controlKey: const ValueKey('circular-variant'),
          value: _variant,
          options: const {
            SfCircularChartVariant.pie: '饼图',
            SfCircularChartVariant.donut: '环形图',
          },
          onChanged: (v) => setState(() => _variant = v),
        ),
        ShowcaseChoice(
          label: '扇区数量',
          property: 'slices',
          value: _count,
          options: const {0: '空数据', 1: '1 项', 2: '2 项', 3: '3 项', 4: '4 项'},
          onChanged: (v) => setState(() => _count = v),
        ),
        if (_count > 0) ...[
          if (_variant == SfCircularChartVariant.donut)
            ShowcaseSlider(
              label: '环宽',
              property: 'ringWidth',
              value: _ringWidth,
              min: 12,
              max: 48,
              onChanged: (v) => setState(() => _ringWidth = v),
            ),
          if (_count > 1) ...[
            ShowcaseSlider(
              label: '扇区间距',
              property: 'gap',
              value: _gap,
              min: 0,
              max: 8,
              onChanged: (v) => setState(() => _gap = v),
            ),
            ShowcaseSlider(
              label: '圆角',
              property: 'cornerRadius',
              value: _corners,
              min: 0,
              max: 10,
              onChanged: (v) => setState(() => _corners = v),
            ),
          ],
          ShowcaseToggle(
            label: '显示图例',
            property: 'showLegend',
            value: _legend,
            onChanged: (v) => setState(() => _legend = v),
          ),
          ShowcaseToggle(
            label: '可选中',
            property: 'interactive',
            value: _interactive,
            onChanged: (v) => setState(() => _interactive = v),
          ),
        ],
      ],
    );
  }
}

List<SfChartSlice> _slices(BuildContext context, int count) {
  final colors = Theme.of(context).extension<AppThemeExtension>()!;
  const values = [40.0, 28.0, 20.0, 12.0];
  const labels = ['餐饮', '交通', '购物', '居住'];
  final palette = [colors.chart1, colors.chart2, colors.chart3, colors.chart4];
  return [
    for (var i = 0; i < count; i++)
      SfChartSlice(
        label: labels[i],
        value: values[i],
        formattedValue: values[i].toStringAsFixed(2),
        color: palette[i],
      ),
  ];
}

class CircularChartPreview extends StatelessWidget {
  const CircularChartPreview({super.key});
  @override
  Widget build(BuildContext context) {
    final slices = _slices(context, 4);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space12,
      children: [
        SfCard(
          title: '饼图',
          child: SfCircularChart(
            slices: slices,
            variant: SfCircularChartVariant.pie,
            showLegend: true,
          ),
        ),
        SfCard(
          title: '自定义中心内容',
          child: SfCircularChart(
            slices: slices,
            ringWidth: AppSpacing.space16,
            center: const SfMetric(
              label: '合计',
              value: Text('100.00'),
              alignment: CrossAxisAlignment.center,
            ),
            showLegend: true,
          ),
        ),
        SfCard(
          title: '迷你环形图',
          child: SfCircularChart(
            slices: slices,
            height: AppSpacing.space40 * 2,
            interactive: false,
            gap: AppSpacing.space2,
            cornerRadius: AppSpacing.space2,
          ),
        ),
      ],
    );
  }
}
