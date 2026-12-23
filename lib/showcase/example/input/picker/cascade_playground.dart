import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

enum _CascadeMode { single, multiple }

class CascadePlayground extends StatefulWidget {
  const CascadePlayground({super.key});

  @override
  State<CascadePlayground> createState() => _CascadePlaygroundState();
}

class _CascadePlaygroundState extends State<CascadePlayground> {
  var _mode = _CascadeMode.single;
  var _layout = SfCascaderLayout.columns;
  var _selectionBehavior = SfCascaderSelectionBehavior.includeNode;
  List<String> _path = const ['浙江', '杭州', '上城'];
  Set<String> _selected = {'杭州'};

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: SizedBox(
      height: AppSpacing.space48 * 5,
      child: _mode == _CascadeMode.single
          ? SfCascader<String>.single(
              options: _options,
              value: _path.last,
              layout: _layout,
              onSelected: (path) => setState(() => _path = path),
            )
          : SfCascader<String>.multiple(
              options: _options,
              selectedValues: _selected,
              layout: _layout,
              selectionBehavior: _selectionBehavior,
              onChanged: (values) => setState(() => _selected = values),
            ),
    ),
    controls: [
      ShowcaseChoice<_CascadeMode>(
        label: '选择方式',
        property: 'mode',
        value: _mode,
        options: const {_CascadeMode.single: '单选', _CascadeMode.multiple: '多选'},
        onChanged: (value) => setState(() => _mode = value),
      ),
      ShowcaseChoice<SfCascaderLayout>(
        label: '布局',
        property: 'layout',
        value: _layout,
        options: const {
          SfCascaderLayout.columns: '分栏',
          SfCascaderLayout.tabs: '路径导航',
          SfCascaderLayout.step: '逐级导航',
        },
        onChanged: (value) => setState(() => _layout = value),
      ),
      if (_mode == _CascadeMode.multiple)
        ShowcaseChoice<SfCascaderSelectionBehavior>(
          label: '多选范围',
          property: 'selectionBehavior',
          value: _selectionBehavior,
          options: const {
            SfCascaderSelectionBehavior.includeNode: '包含父节点',
            SfCascaderSelectionBehavior.descendantsOnly: '仅叶节点',
          },
          onChanged: (behavior) => setState(() {
            _selectionBehavior = behavior;
            _selected = behavior == SfCascaderSelectionBehavior.includeNode
                ? {'杭州'}
                : {'上城'};
          }),
        ),
    ],
  );
}

const _options = <SfPickerOption<String>>[
  SfPickerOption(
    value: '浙江',
    label: '浙江',
    children: [
      SfPickerOption(
        value: '杭州',
        label: '杭州',
        children: [
          SfPickerOption(value: '上城', label: '上城'),
          SfPickerOption(value: '西湖', label: '西湖'),
        ],
      ),
      SfPickerOption(value: '宁波', label: '宁波'),
    ],
  ),
  SfPickerOption(
    value: '江苏',
    label: '江苏',
    children: [SfPickerOption(value: '南京', label: '南京')],
  ),
];
