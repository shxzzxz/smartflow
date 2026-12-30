import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class SelectionPlayground extends StatefulWidget {
  const SelectionPlayground({super.key, required this.kind});
  final String kind;
  @override
  State<SelectionPlayground> createState() => _SelectionPlaygroundState();
}

class _SelectionPlaygroundState extends State<SelectionPlayground> {
  var _finish = SfSurfaceFinish.soft;
  var _enabled = true;
  var _checked = true;
  var _compact = false;
  var _alternate = false;
  var _loading = false;
  var _drag = true;
  var _icon = false;
  var _ticks = true;
  var _indicator = true;
  var _preset = SfChipPreset.tonal;
  var _chipSize = SfChipSize.medium;
  var _mode = '分档';
  var _progress = .6;
  var _count = 5;
  var _step = 1;
  int? _radio = 0;
  bool _toggleable = false;
  void _select(bool value) => setState(() => _checked = value);

  @override
  Widget build(BuildContext context) {
    final size = _compact ? SfSelectionSize.small : SfSelectionSize.medium;
    final controls = <Widget>[];
    late final Widget preview;
    switch (widget.kind) {
      case 'switch':
        preview = SfSwitch(
          value: _checked,
          loading: _loading,
          dragEnabled: _drag,
          thumbIcon: _icon ? Icon(_checked ? Icons.check : Icons.close) : null,
          style: SfSwitchStyle(
            material: _finish,
            size: _compact ? SfSwitchSize.small : SfSwitchSize.medium,
          ),
          onChanged: _enabled ? _select : null,
        );
        controls.addAll([
          ShowcaseToggle(
            label: '滑块图标',
            property: 'thumbIcon',
            value: _icon,
            onChanged: (value) => setState(() => _icon = value),
          ),
          ShowcaseToggle(
            label: '允许拖动',
            property: 'dragEnabled',
            value: _drag,
            onChanged: (value) => setState(() => _drag = value),
          ),
          ShowcaseToggle(
            label: '加载中',
            property: 'loading',
            value: _loading,
            onChanged: (value) => setState(() => _loading = value),
          ),
        ]);
      case 'checkbox':
        preview = SfCheckbox(
          value: _checked,
          onChanged: _enabled ? _select : null,
          style: SfCheckboxStyle(
            size: size,
            material: _finish,
            shape: _alternate
                ? SfCheckboxShape.roundedSquare
                : SfCheckboxShape.circle,
          ),
        );
        controls.add(
          ShowcaseToggle(
            label: '圆角方形',
            property: 'style.shape',
            value: _alternate,
            onChanged: (value) => setState(() => _alternate = value),
          ),
        );
      case 'radio':
        preview = RadioGroup<int>(
          groupValue: _radio,
          onChanged: (value) => setState(() => _radio = value),
          child: Wrap(
            children: [
              for (var i = 0; i < 3; i++)
                SfRadio<int>(
                  value: i,
                  enabled: _enabled,
                  semanticLabel: '选项 ${i + 1}',
                  toggleable: _toggleable,
                  style: SfRadioStyle(
                    size: size,
                    material: _finish,
                    variant: _alternate
                        ? SfRadioVariant.checkmark
                        : SfRadioVariant.dot,
                  ),
                ),
            ],
          ),
        );
        controls.addAll([
          ShowcaseToggle(
            label: '对勾式',
            property: 'style.variant',
            value: _alternate,
            onChanged: (value) => setState(() => _alternate = value),
          ),
          ShowcaseToggle(
            label: '允许取消',
            property: 'toggleable',
            value: _toggleable,
            onChanged: (value) => setState(() => _toggleable = value),
          ),
        ]);
      case 'slider':
        preview = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${(_progress * 100).round()}%', textAlign: TextAlign.center),
            SfSlider(
              value: _progress,
              style: SfSliderStyle(
                material: _finish,
                variant: _alternate
                    ? SfSliderVariant.slim
                    : SfSliderVariant.filled,
              ),
              divisions: _mode == '分档' ? 10 : null,
              keyPoints: _mode == '磁吸' ? const [.25, .5, .75] : const [],
              showTicks: _ticks,
              showValueIndicator: _indicator,
              valueFormatter: (v) => '${(v * 100).round()}%',
              onChanged: _enabled
                  ? (value) => setState(() => _progress = value)
                  : null,
            ),
          ],
        );
        controls.addAll([
          ShowcaseToggle(
            label: '细轨式',
            property: 'style.variant',
            value: _alternate,
            onChanged: (value) => setState(() => _alternate = value),
          ),
          ShowcaseChoice<String>(
            label: '调节方式',
            property: 'divisions / keyPoints',
            value: _mode,
            options: const {'连续': '连续', '分档': '分档', '磁吸': '磁吸'},
            onChanged: (value) => setState(() {
              _mode = value;
              if (_mode == '分档') _progress = (_progress * 10).round() / 10;
            }),
          ),
          if (_mode != '连续')
            ShowcaseToggle(
              label: '显示刻度',
              property: 'showTicks',
              value: _ticks,
              onChanged: (value) => setState(() => _ticks = value),
            ),
          ShowcaseToggle(
            label: '显示数值',
            property: 'showValueIndicator',
            value: _indicator,
            onChanged: (value) => setState(() => _indicator = value),
          ),
        ]);
      case 'stepper':
        preview = SfStepper(
          semanticLabel: '数值',
          value: _count,
          min: 0,
          max: 10,
          step: _step,
          enabled: _enabled,
          size: _compact ? SfStepperSize.small : SfStepperSize.medium,
          style: SfStepperStyle(material: _finish),
          onChanged: (value) => setState(() => _count = value),
        );
        controls.add(
          ShowcaseStepper(
            label: '步长',
            property: 'step',
            value: _step,
            min: 1,
            max: 5,
            onChanged: (value) => setState(() => _step = value),
          ),
        );
      case 'chip':
        preview = SfChip(
          label: '本月支出',
          selected: _checked,
          onSelected: _enabled ? _select : null,
          style: SfChipStyle(
            preset: _preset,
            size: _chipSize,
            material: _finish,
          ),
          showCheckmark: _alternate,
        );
        controls.addAll([
          ShowcaseChoice<SfChipPreset>(
            label: '样式',
            property: 'style.preset',
            value: _preset,
            options: const {
              SfChipPreset.tonal: '柔和',
              SfChipPreset.filled: '填充',
              SfChipPreset.outlined: '描边',
            },
            onChanged: (value) => setState(() => _preset = value),
          ),
          ShowcaseChoice<SfChipSize>(
            label: '尺寸',
            property: 'style.size',
            value: _chipSize,
            options: const {
              SfChipSize.small: '小',
              SfChipSize.medium: '中',
              SfChipSize.large: '大',
            },
            onChanged: (value) => setState(() => _chipSize = value),
          ),
          ShowcaseToggle(
            label: '选择标记',
            property: 'showCheckmark',
            value: _alternate,
            onChanged: (value) => setState(() => _alternate = value),
          ),
        ]);
      default:
        throw ArgumentError.value(widget.kind);
    }
    return ShowcasePlayground(
      preview: Center(child: preview),
      controls: [
        if (widget.kind != 'slider' && widget.kind != 'chip')
          ShowcaseToggle(
            label: '紧凑尺寸',
            property: widget.kind == 'stepper' ? 'size' : 'style.size',
            value: _compact,
            onChanged: (value) => setState(() => _compact = value),
          ),
        ShowcaseChoice<SfSurfaceFinish>(
          label: '材质',
          property: 'style.material',
          value: _finish,
          options: const {
            SfSurfaceFinish.soft: '柔光',
            SfSurfaceFinish.flat: '平面',
            SfSurfaceFinish.translucent: '半透明',
            SfSurfaceFinish.frosted: '磨砂',
            SfSurfaceFinish.glass: '玻璃',
          },
          onChanged: (value) => setState(() => _finish = value),
        ),
        ...controls,
        ShowcaseToggle(
          label: '可用',
          property: switch (widget.kind) {
            'radio' || 'stepper' => 'enabled',
            'chip' => 'onSelected',
            _ => 'onChanged',
          },
          value: _enabled,
          onChanged: (value) => setState(() => _enabled = value),
        ),
      ],
    );
  }
}
