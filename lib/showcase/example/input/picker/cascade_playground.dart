import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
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
  List<String> _path = const ['浙江', '杭州', '上城'];
  Set<String> _selected = {'杭州'};

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton(
          onPressed: _open,
          child: Text(_mode == _CascadeMode.single ? '选择层级' : '选择多个项目'),
        ),
        Text(
          _mode == _CascadeMode.single
              ? '当前路径：${_path.join(' / ')}'
              : '已选 ${_selected.length} 项：${_selected.join('、')}',
        ),
      ],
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
    ],
  );

  Future<void> _open() async {
    if (_mode == _CascadeMode.single) {
      final path = await showSfSingleCascaderSheet<String>(
        context: context,
        title: '选择项目',
        options: _options,
        value: _path.last,
        layout: _layout,
      );
      if (path != null && mounted) setState(() => _path = [path]);
      return;
    }
    final selected = await showSfMultiCascaderSheet<String>(
      context: context,
      title: '选择项目',
      options: _options,
      selectedValues: _selected,
      layout: _layout,
    );
    if (selected != null && mounted) setState(() => _selected = selected);
  }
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
