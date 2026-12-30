import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class MetricPlayground extends StatefulWidget {
  const MetricPlayground({super.key});

  @override
  State<MetricPlayground> createState() => _MetricPlaygroundState();
}

class _MetricPlaygroundState extends State<MetricPlayground> {
  var _layout = SfMetricLayout.labelAbove;
  var _size = SfMetricSize.medium;
  var _alignment = CrossAxisAlignment.start;
  var _unit = true;
  var _supporting = true;
  var _leading = false;
  var _trailing = false;
  var _highlight = false;
  var _value = 128;

  @override
  Widget build(BuildContext context) => ShowcaseTabbedPlayground(
    tabLabels: const ['常用', '排版', '外观'],
    backgroundTab: 2,
    preview: SfMetric(
      label: '交易笔数',
      value: SfRollingNumber(value: _value),
      unit: _unit ? '笔' : null,
      leading: _leading ? const Icon(Icons.insights_outlined) : null,
      trailing: _trailing
          ? const SfLabel(label: '本月', size: SfLabelSize.small)
          : null,
      supporting: _supporting ? const Text('较上月增加 12 笔') : null,
      layout: _layout,
      size: _size,
      alignment: _alignment,
      style: _highlight
          ? SfMetricStyle(
              valueStyle: TextStyle(
                color: Theme.of(context).colorScheme.primary,
              ),
            )
          : null,
    ),
    common: [
      ShowcaseStepper(
        label: '数值',
        property: 'value',
        value: _value,
        min: 0,
        onChanged: (value) => setState(() => _value = value),
      ),
      ShowcaseToggle(
        label: '单位',
        property: 'unit',
        value: _unit,
        onChanged: (v) => setState(() => _unit = v),
      ),
      ShowcaseToggle(
        label: '前置图标',
        property: 'leading',
        value: _leading,
        onChanged: (v) => setState(() => _leading = v),
      ),
      ShowcaseToggle(
        label: '附加内容',
        property: 'trailing',
        value: _trailing,
        onChanged: (v) => setState(() => _trailing = v),
      ),
      ShowcaseToggle(
        label: '辅助信息',
        property: 'supporting',
        value: _supporting,
        onChanged: (v) => setState(() => _supporting = v),
      ),
    ],
    appearance: [
      ShowcaseChoice(
        label: '排版',
        property: 'layout',
        value: _layout,
        options: const {
          SfMetricLayout.labelAbove: '标题在上',
          SfMetricLayout.labelBelow: '标题在下',
          SfMetricLayout.inline: '横向',
        },
        onChanged: (v) => setState(() => _layout = v),
      ),
      ShowcaseChoice(
        label: '对齐',
        property: 'alignment',
        value: _alignment,
        options: const {
          CrossAxisAlignment.start: '起始',
          CrossAxisAlignment.center: '居中',
          CrossAxisAlignment.end: '末尾',
        },
        onChanged: (v) => setState(() => _alignment = v),
      ),
    ],
    interaction: [
      ShowcaseChoice(
        label: '尺寸',
        property: 'size',
        value: _size,
        options: const {
          SfMetricSize.small: '小',
          SfMetricSize.medium: '中',
          SfMetricSize.large: '大',
          SfMetricSize.extraLarge: '特大',
        },
        onChanged: (v) => setState(() => _size = v),
      ),
      ShowcaseToggle(
        label: '强调数值',
        property: 'style.valueStyle',
        value: _highlight,
        onChanged: (v) => setState(() => _highlight = v),
      ),
    ],
  );
}
