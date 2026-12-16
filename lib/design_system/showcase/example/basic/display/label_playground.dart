import 'package:flutter/material.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/widget/display/app_label.dart';

class LabelPlayground extends StatefulWidget {
  const LabelPlayground({super.key});

  @override
  State<LabelPlayground> createState() => _LabelPlaygroundState();
}

class _LabelPlaygroundState extends State<LabelPlayground> {
  var _variant = AppLabelVariant.subtle;
  var _size = AppLabelSize.regular;
  var _tone = AppLabelTone.neutral;
  var _longText = false;
  var _leading = false;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    onReset: () => setState(() {
      _variant = AppLabelVariant.subtle;
      _size = AppLabelSize.regular;
      _tone = AppLabelTone.neutral;
      _longText = false;
      _leading = false;
    }),
    preview: Align(
      alignment: AlignmentDirectional.centerStart,
      child: AppLabel(
        key: const ValueKey('playground-label'),
        label: _longText ? '较长的内容标注在当前可用宽度内省略，完整内容仍可被读出' : '内容标注',
        variant: _variant,
        size: _size,
        tone: _tone,
        leading: _leading ? const Icon(Icons.bookmark_outline) : null,
      ),
    ),
    controls: [
      ShowcaseChoice<AppLabelVariant>(
        label: '变体',
        property: 'variant',
        controlKey: const ValueKey('label-variant'),
        value: _variant,
        options: const {
          AppLabelVariant.subtle: '柔和填充',
          AppLabelVariant.outlined: '描边',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseChoice<AppLabelSize>(
        label: '尺寸',
        property: 'size',
        value: _size,
        options: const {AppLabelSize.regular: '常规', AppLabelSize.compact: '紧凑'},
        onChanged: (value) => setState(() => _size = value),
      ),
      ShowcaseChoice<AppLabelTone>(
        label: '语义',
        property: 'tone',
        value: _tone,
        options: const {AppLabelTone.neutral: '中性', AppLabelTone.primary: '主题'},
        onChanged: (value) => setState(() => _tone = value),
      ),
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
    ],
  );
}
