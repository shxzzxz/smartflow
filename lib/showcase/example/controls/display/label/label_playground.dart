import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';

class LabelPlayground extends StatefulWidget {
  const LabelPlayground({super.key});

  @override
  State<LabelPlayground> createState() => _LabelPlaygroundState();
}

class _LabelPlaygroundState extends State<LabelPlayground> {
  var _variant = SfLabelVariant.tonal;
  var _size = SfLabelSize.medium;
  var _tone = SfStatusTone.neutral;
  var _longText = false;
  var _leading = false;
  bool _trailing = false;
  var _shape = SfLabelShape.rounded;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    preview: Align(
      alignment: AlignmentDirectional.centerStart,
      child: SfLabel(
        key: const ValueKey('playground-label'),
        label: _longText ? '较长的内容标注在当前可用宽度内省略，完整内容仍可被读出' : '内容标注',
        variant: _variant,
        shape: _shape,
        trailing: _trailing ? const Icon(Icons.check_rounded) : null,
        size: _size,
        tone: _tone,
        leading: _leading ? const Icon(Icons.bookmark_outline) : null,
      ),
    ),
    controls: [
      ShowcaseToggle(
        label: '长文案',
        property: 'label',
        value: _longText,
        onChanged: (value) => setState(() => _longText = value),
      ),
      ShowcaseToggle(
        label: '前置图标',
        property: 'leading',
        value: _leading,
        onChanged: (value) => setState(() => _leading = value),
      ),
      ShowcaseChoice<SfLabelVariant>(
        label: '变体',
        property: 'variant',
        controlKey: const ValueKey('label-variant'),
        value: _variant,
        options: const {
          SfLabelVariant.tonal: '柔和填充',
          SfLabelVariant.outlined: '描边',
          SfLabelVariant.filled: '实色',
          SfLabelVariant.plain: '无背景',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseChoice(
        label: '形状',
        property: 'shape',
        value: _shape,
        options: const {SfLabelShape.rounded: '圆角', SfLabelShape.pill: '胶囊'},
        onChanged: (v) => setState(() => _shape = v),
      ),
      ShowcaseToggle(
        label: '后置图标',
        property: 'trailing',
        value: _trailing,
        onChanged: (v) => setState(() => _trailing = v),
      ),
      ShowcaseChoice<SfLabelSize>(
        label: '尺寸',
        property: 'size',
        value: _size,
        options: const {
          SfLabelSize.medium: '常规',
          SfLabelSize.small: '紧凑',
          SfLabelSize.large: '大',
        },
        onChanged: (value) => setState(() => _size = value),
      ),
      ShowcaseChoice<SfStatusTone>(
        label: '语义',
        property: 'tone',
        value: _tone,
        options: const {
          SfStatusTone.neutral: '中性',
          SfStatusTone.primary: '主题',
          SfStatusTone.info: '信息',
          SfStatusTone.success: '成功',
          SfStatusTone.warning: '警告',
          SfStatusTone.danger: '危险',
        },
        onChanged: (value) => setState(() => _tone = value),
      ),
    ],
  );
}
