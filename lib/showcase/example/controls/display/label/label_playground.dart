import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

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
  var _trailing = false;
  var _shape = SfLabelShape.rounded;
  var _finish = SfSurfaceFinish.auto;
  var _blur = true;

  @override
  Widget build(BuildContext context) => ShowcaseTabbedPlayground(
    tabLabels: const ['常用', '外观', '材质'],
    backgroundTab: 2,
    defaultBackground: _finish.supportsBlur
        ? ShowcaseBackground.landscape
        : ShowcaseBackground.dots,
    preview: SfLabel(
      key: const ValueKey('playground-label'),
      label: _longText ? '较长的内容标注与完整无障碍文案' : '内容标注',
      variant: _variant,
      shape: _shape,
      trailing: _trailing ? const Icon(Icons.check_rounded) : null,
      size: _size,
      tone: _tone,
      leading: _leading ? const Icon(Icons.bookmark_outline) : null,
      style: SfLabelStyle(material: _finish, materialBackdrop: _blur),
    ),
    common: [
      ShowcaseToggle(
        label: '长文案',
        property: 'label',
        value: _longText,
        onChanged: (v) => setState(() => _longText = v),
      ),
      ShowcaseToggle(
        label: '前置图标',
        property: 'leading',
        value: _leading,
        onChanged: (v) => setState(() => _leading = v),
      ),
      ShowcaseToggle(
        label: '后置图标',
        property: 'trailing',
        value: _trailing,
        onChanged: (v) => setState(() => _trailing = v),
      ),
      ShowcaseChoice(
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
        onChanged: (v) => setState(() => _tone = v),
      ),
    ],
    appearance: [
      ShowcaseChoice(
        label: '变体',
        property: 'variant',
        controlKey: const ValueKey('label-variant'),
        value: _variant,
        options: const {
          SfLabelVariant.tonal: '柔和填充',
          SfLabelVariant.outlined: '描边',
          SfLabelVariant.filled: '实色',
          SfLabelVariant.plain: '纯文本',
        },
        onChanged: (v) => setState(() => _variant = v),
      ),
      ShowcaseChoice(
        label: '形状',
        property: 'shape',
        value: _shape,
        options: const {SfLabelShape.rounded: '圆角', SfLabelShape.pill: '胶囊'},
        onChanged: (v) => setState(() => _shape = v),
      ),
      ShowcaseChoice(
        label: '尺寸',
        property: 'size',
        value: _size,
        options: const {
          SfLabelSize.small: '小',
          SfLabelSize.medium: '中',
          SfLabelSize.large: '大',
        },
        onChanged: (v) => setState(() => _size = v),
      ),
    ],
    interaction: [
      if (_variant != SfLabelVariant.plain)
        ShowcaseChoice(
          label: '表面材质',
          property: 'style.material',
          value: _finish,
          options: const {
            SfSurfaceFinish.auto: '自动',
            SfSurfaceFinish.flat: '平面',
            SfSurfaceFinish.soft: '轻质感',
            SfSurfaceFinish.translucent: '半透明',
            SfSurfaceFinish.frosted: '磨砂',
            SfSurfaceFinish.glass: '玻璃',
          },
          onChanged: (v) => setState(() => _finish = v),
        ),
      if (_variant != SfLabelVariant.plain &&
          _finish.supportsBlur &&
          !MediaQuery.highContrastOf(context))
        ShowcaseToggle(
          label: '背景模糊',
          property: 'style.materialBackdrop',
          value: _blur,
          onChanged: (v) => setState(() => _blur = v),
        ),
    ],
  );
}
