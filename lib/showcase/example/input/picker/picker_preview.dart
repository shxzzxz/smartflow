import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

enum _PickerDemoMode { single, number, columns, linked }

class PickerPlayground extends StatefulWidget {
  const PickerPlayground({super.key});

  @override
  State<PickerPlayground> createState() => _PickerPlaygroundState();
}

class _PickerPlaygroundState extends State<PickerPlayground> {
  var _mode = _PickerDemoMode.single;
  var _visibleItemCount = 5;
  var _selectionMaterial = SfSurfaceFinish.soft;
  var _step = 1;
  var _disableOption = false;
  var _wrapAround = false;
  var _single = 3;
  var _number = 6;
  var _settled = '3';
  List<int?> _columns = const [2, 20];
  List<int?> _linked = const [1, 11];

  List<SfPickerOption<int>> _linkedOptions(List<int?> selected, int column) {
    if (column == 0) {
      return const [
        SfPickerOption(value: 1, label: '浙江'),
        SfPickerOption(value: 2, label: '江苏'),
      ];
    }
    return selected.first == 1
        ? const [
            SfPickerOption(value: 11, label: '杭州'),
            SfPickerOption(value: 12, label: '宁波'),
          ]
        : const [
            SfPickerOption(value: 21, label: '南京'),
            SfPickerOption(value: 22, label: '苏州'),
          ];
  }

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _picker(),
        Text('当前：$_currentLabel', style: context.appTextStyles.formValue),
        Text('落稳：$_settled', style: context.appTextStyles.listSupporting),
      ],
    ),
    controls: [
      ShowcaseChoice<_PickerDemoMode>(
        label: '滚轮模式',
        property: 'mode',
        value: _mode,
        options: const {
          _PickerDemoMode.single: '单列',
          _PickerDemoMode.number: '数字',
          _PickerDemoMode.columns: '多列',
          _PickerDemoMode.linked: '联动',
        },
        onChanged: (value) => setState(() => _mode = value),
      ),
      ShowcaseChoice<int>(
        label: '可见行数',
        property: 'visibleItemCount',
        value: _visibleItemCount,
        options: const {3: '3 行', 5: '5 行', 7: '7 行'},
        onChanged: (value) => setState(() => _visibleItemCount = value),
      ),
      ShowcaseChoice<SfSurfaceFinish>(
        label: '选中材质',
        property: 'selectionMaterial',
        value: _selectionMaterial,
        options: const {
          SfSurfaceFinish.flat: '平面',
          SfSurfaceFinish.soft: '柔和',
          SfSurfaceFinish.translucent: '半透明',
          SfSurfaceFinish.frosted: '磨砂',
          SfSurfaceFinish.glass: '玻璃',
        },
        onChanged: (value) => setState(() => _selectionMaterial = value),
      ),
      ShowcaseToggle(
        label: '循环滚动',
        property: 'wrapAround',
        value: _wrapAround,
        onChanged: (value) => setState(() => _wrapAround = value),
      ),
      if (_mode == _PickerDemoMode.number)
        ShowcaseChoice<int>(
          label: '步长',
          property: 'step',
          value: _step,
          options: const {1: '1', 2: '2', 5: '5'},
          onChanged: (value) => setState(() => _step = value),
        ),
      if (_mode == _PickerDemoMode.single)
        ShowcaseToggle(
          label: '禁用第三项',
          property: 'SfPickerOption.enabled',
          value: _disableOption,
          onChanged: (value) => setState(() => _disableOption = value),
        ),
    ],
  );

  String get _currentLabel => switch (_mode) {
    _PickerDemoMode.single => '选项 $_single',
    _PickerDemoMode.number => '$_number',
    _PickerDemoMode.columns =>
      _columns.map((value) => value ?? '—').join(' / '),
    _PickerDemoMode.linked => _linked.map((value) => value ?? '—').join(' / '),
  };

  Widget _picker() => switch (_mode) {
    _PickerDemoMode.single => SfPicker<int>.single(
      options: [
        const SfPickerOption(value: 1, label: '第一项'),
        const SfPickerOption(value: 2, label: '第二项'),
        SfPickerOption(value: 3, label: '第三项', enabled: !_disableOption),
        const SfPickerOption(value: 4, label: '第四项'),
        const SfPickerOption(value: 5, label: '第五项'),
      ],
      value: _single,
      visibleItemCount: _visibleItemCount,
      selectionMaterial: _selectionMaterial,
      wrapAround: _wrapAround,
      onChanged: (value) => setState(() => _single = value),
      onChangeEnd: (value) => setState(() => _settled = '选项 $value'),
    ),
    _PickerDemoMode.number => SfPicker<int>.number(
      value: _number,
      min: 0,
      max: 30,
      step: _step,
      visibleItemCount: _visibleItemCount,
      selectionMaterial: _selectionMaterial,
      wrapAround: _wrapAround,
      onChanged: (value) => setState(() => _number = value),
      onChangeEnd: (value) => setState(() => _settled = '$value'),
    ),
    _PickerDemoMode.columns => SfPicker<int>.columns(
      columns: [
        SfPickerColumn(
          label: '类别',
          value: _columns[0],
          options: const [
            SfPickerOption(value: 1, label: '日常'),
            SfPickerOption(value: 2, label: '家庭'),
            SfPickerOption(value: 3, label: '其他'),
          ],
        ),
        SfPickerColumn(
          label: '数量',
          value: _columns[1],
          options: const [
            SfPickerOption(value: 10, label: '10'),
            SfPickerOption(value: 20, label: '20'),
            SfPickerOption(value: 30, label: '30'),
          ],
        ),
      ],
      visibleItemCount: _visibleItemCount,
      selectionMaterial: _selectionMaterial,
      wrapAround: _wrapAround,
      onChanged: (values) => setState(() => _columns = values),
      onChangeEnd: (values) => setState(
        () => _settled = values.map((value) => value ?? '—').join(' / '),
      ),
    ),
    _PickerDemoMode.linked => SfPicker<int>.linked(
      columnCount: 2,
      optionsBuilder: _linkedOptions,
      selectedValues: _linked,
      visibleItemCount: _visibleItemCount,
      selectionMaterial: _selectionMaterial,
      wrapAround: _wrapAround,
      onChanged: (values) => setState(() => _linked = values),
      onChangeEnd: (values) => setState(
        () => _settled = values.map((value) => value ?? '—').join(' / '),
      ),
    ),
  };
}

class PickerPreview extends StatefulWidget {
  const PickerPreview({super.key});

  @override
  State<PickerPreview> createState() => _PickerPreviewState();
}

class _PickerPreviewState extends State<PickerPreview> {
  var _value = 3;

  @override
  Widget build(BuildContext context) => SfPicker<int>.single(
    options: const [
      SfPickerOption(value: 1, label: '第一项'),
      SfPickerOption(value: 2, label: '第二项'),
      SfPickerOption(value: 3, label: '第三项'),
      SfPickerOption(value: 4, label: '第四项'),
      SfPickerOption(value: 5, label: '第五项'),
    ],
    value: _value,
    onChanged: (value) => setState(() => _value = value),
  );
}
