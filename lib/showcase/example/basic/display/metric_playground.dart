import 'package:flutter/material.dart';

import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/widget/display/app_metric.dart';

class MetricPlayground extends StatefulWidget {
  const MetricPlayground({super.key});

  @override
  State<MetricPlayground> createState() => _MetricPlaygroundState();
}

class _MetricPlaygroundState extends State<MetricPlayground> {
  var _size = AppMetricSize.regular;
  var _position = AppMetricLabelPosition.above;
  var _alignment = CrossAxisAlignment.start;
  var _textValue = false;
  var _unit = true;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _size = AppMetricSize.regular;
      _position = AppMetricLabelPosition.above;
      _alignment = CrossAxisAlignment.start;
      _textValue = false;
      _unit = true;
    }),
    preview: AppMetric(
      key: const ValueKey('playground-metric'),
      label: '示例指标',
      value: Text(_textValue ? '较长的文本指标按可用宽度自然换行' : '128'),
      unit: _unit && !_textValue ? '项' : null,
      supportingText: '辅助说明',
      size: _size,
      labelPosition: _position,
      alignment: _alignment,
    ),
    controls: [
      ShowcaseToggle(
        label: '长文本值',
        property: 'value',
        value: _textValue,
        onChanged: (value) => setState(() => _textValue = value),
      ),
      if (!_textValue)
        ShowcaseToggle(
          label: '单位',
          property: 'unit',
          value: _unit,
          onChanged: (value) => setState(() => _unit = value),
        ),
      ShowcaseChoice<AppMetricSize>(
        label: '尺寸',
        property: 'size',
        value: _size,
        options: const {
          AppMetricSize.regular: '常规',
          AppMetricSize.emphasized: '强调',
        },
        onChanged: (value) => setState(() => _size = value),
      ),
      ShowcaseChoice<AppMetricLabelPosition>(
        label: '标签位置',
        property: 'labelPosition',
        value: _position,
        options: const {
          AppMetricLabelPosition.above: '值上方',
          AppMetricLabelPosition.below: '值下方',
        },
        onChanged: (value) => setState(() => _position = value),
      ),
      ShowcaseChoice<CrossAxisAlignment>(
        label: '对齐',
        property: 'alignment',
        value: _alignment,
        options: const {
          CrossAxisAlignment.start: '起点',
          CrossAxisAlignment.center: '居中',
          CrossAxisAlignment.end: '终点',
        },
        onChanged: (value) => setState(() => _alignment = value),
      ),
    ],
  );
}
