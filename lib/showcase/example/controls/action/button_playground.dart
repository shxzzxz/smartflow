import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/token/typography.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';
import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import 'button_stage.dart';

enum _Width { wrap, medium, large, fill }

enum _Shape { capsule, smooth, rounded }

enum _Content { label, leading, trailing, description }

enum _ParameterTab {
  common('常用'),
  appearance('外观'),
  interaction('交互');

  const _ParameterTab(this.label);
  final String label;
}

class ButtonPlayground extends StatefulWidget {
  const ButtonPlayground({super.key, required this.family});
  final SfButtonFamily family;
  @override
  State<ButtonPlayground> createState() => _ButtonPlaygroundState();
}

class _ButtonPlaygroundState extends State<ButtonPlayground>
    with SingleTickerProviderStateMixin {
  late final _tabs = TabController(
    length: _ParameterTab.values.length,
    vsync: this,
  );

  bool get _segments => widget.family == SfButtonFamily.segmented;
  bool get _icon => widget.family == SfButtonFamily.icon;
  bool get _floating => widget.family == SfButtonFamily.floating;
  bool get _button => widget.family == SfButtonFamily.button;
  late var _preset = switch (widget.family) {
    SfButtonFamily.icon => SfButtonPreset.borderless,
    SfButtonFamily.segmented => SfButtonPreset.tonal,
    _ => SfButtonPreset.primary,
  };
  late var _tone = _icon ? SfActionTone.neutral : SfActionTone.primary;
  late var _size = _button ? SfButtonSize.large : SfButtonSize.medium;
  var _shape = _Shape.capsule;
  var _content = _Content.label;
  var _width = _Width.wrap;
  ButtonBackground? _background;
  ButtonBackground get _previewBackground =>
      _background ??
      (_preset == SfButtonPreset.transparent
          ? ButtonBackground.accent
          : ButtonBackground.dots);
  var _finish = SfSurfaceFinish.auto;
  var _blurEnabled = true;
  var _layout = SfSegmentLayout.compact;
  var _overflow = SfSegmentOverflow.scroll;
  var _count = 3;
  var _drag = true;
  var _haptic = true;
  var _enabled = true;
  var _loading = false;
  var _long = false;
  var _extended = true;
  var _visible = true;
  var _position = Alignment.center;
  var _raised = true;
  var _accentIndicator = false;
  var _selected = 0;
  var _pressScaleEnabled = true;

  void _tap() {
    if (_icon) {
      setState(() => _selected = 1 - _selected);
    } else {
      showcaseMessage(context, '已触发操作');
    }
  }

  SfButtonColors _colors() {
    if (!_accentIndicator) return SfButtonColors(tone: _tone);
    final scheme = Theme.of(context).colorScheme;
    final (accent, onAccent) = switch (_tone) {
      SfActionTone.primary => (scheme.primary, scheme.onPrimary),
      SfActionTone.neutral => (scheme.onSurface, scheme.surface),
      SfActionTone.danger => (scheme.error, scheme.onError),
    };
    WidgetStateProperty<Color?> selectedColor(Color color) =>
        WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? color : null,
        );
    return SfButtonColors(
      tone: _tone,
      background: selectedColor(accent),
      foreground: selectedColor(onAccent),
    );
  }

  Widget _preview() {
    final radius = BorderRadius.circular(AppRadius.radiusXl);
    final shape = switch (_shape) {
      _Shape.capsule => const StadiumBorder(),
      _Shape.smooth => RoundedSuperellipseBorder(borderRadius: radius),
      _Shape.rounded => RoundedRectangleBorder(borderRadius: radius),
    };
    final style = SfButtonStyle(
      preset: _preset,
      size: _size,
      shape: shape,
      elevation: _raised ? null : 0,
      colors: _colors(),
      material: _finish,
      materialBackdrop: _blurEnabled,
    );
    final action = _enabled ? _tap : null;
    final desc = _content == _Content.description;
    return switch (widget.family) {
      SfButtonFamily.button => SizedBox(
        width: switch (_width) {
          _Width.wrap => null,
          _Width.medium => 152,
          _Width.large => 272,
          _Width.fill => double.infinity,
        },
        child: SfButton(
          key: const ValueKey('playground-button'),
          label: _long
              ? '确认并继续下一步操作'
              : desc
              ? '立即更新'
              : '确认',
          description: desc ? '约需 2 分钟' : null,
          leading: _content == _Content.leading
              ? const Icon(Icons.add_rounded)
              : null,
          trailing: _content == _Content.trailing
              ? const Icon(Icons.chevron_right_rounded)
              : null,
          loading: _loading,
          style: style,
          pressScaleEnabled: _pressScaleEnabled,
          onPressed: action,
        ),
      ),
      SfButtonFamily.icon => SfIconButton(
        tooltip: '收藏',
        icon: const Icon(Icons.star_outline_rounded),
        selectedIcon: const Icon(Icons.star_rounded),
        selected: _selected == 1,
        loading: _loading,
        style: style,
        pressScaleEnabled: _pressScaleEnabled,
        onPressed: action,
      ),
      SfButtonFamily.floating => SfFloatingActionButton(
        icon: const Icon(Icons.add),
        label: '新建',
        visible: _visible,
        extended: _extended,
        style: style,
        pressScaleEnabled: _pressScaleEnabled,
        onPressed: action,
      ),
      SfButtonFamily.segmented => SfSegmentedButton<int>(
        key: const ValueKey('playground-segment'),
        segments: [
          for (var i = 0; i < _count; i++)
            SfSegment(
              value: i,
              label: const ['本周', '本月', '年度', '自定义', '全部'][i],
            ),
        ],
        selected: _selected,
        layout: _layout,
        overflow: _overflow,
        dragEnabled: _drag,
        hapticFeedback: _haptic,
        style: style,
        onChanged: !_enabled
            ? null
            : (value) => setState(() => _selected = value),
      ),
    };
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _tabs,
    child: ButtonStage(
      background: _previewBackground,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppSpacing.space48 * 2),
        child: Align(
          alignment: _position,
          heightFactor: 1,
          widthFactor: _floating ? null : 1,
          child: _preview(),
        ),
      ),
    ),
    builder: (context, preview) => ShowcasePlayground(
      preview: preview!,
      previewOnPage: true,
      controlTabs: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidth =
              MediaQuery.textScalerOf(context).scale(AppTypography.fontSizeMd) *
              2;
          final scrollable =
              (labelWidth + AppSpacing.space24) * _tabs.length >
              constraints.maxWidth;
          return TabBar(
            controller: _tabs,
            isScrollable: scrollable,
            tabAlignment: scrollable ? TabAlignment.center : TabAlignment.fill,
            labelPadding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space12,
            ),
            tabs: [
              for (final tab in _ParameterTab.values) Tab(text: tab.label),
            ],
          );
        },
      ),
      controls: switch (_ParameterTab.values[_tabs.index]) {
        _ParameterTab.common => _commonControls(),
        _ParameterTab.appearance => _appearanceControls(),
        _ParameterTab.interaction => _interactionControls(),
      },
    ),
  );

  List<Widget> _commonControls() => [
    if (_segments) ...[
      ShowcaseChoice(
        label: '分段布局',
        property: 'layout',
        value: _layout,
        options: const {
          SfSegmentLayout.compact: '紧凑',
          SfSegmentLayout.expanded: '等宽铺满',
          SfSegmentLayout.intrinsic: '按内容分配',
        },
        onChanged: (v) => setState(() => _layout = v),
      ),
      ShowcaseChoice(
        label: '选项数量',
        property: 'segments',
        value: _count,
        options: const {2: '2', 3: '3', 4: '4', 5: '5'},
        onChanged: (v) => setState(() {
          _count = v;
          if (_selected >= v) _selected = 0;
        }),
      ),
      ShowcaseChoice(
        label: '空间不足时',
        property: 'overflow',
        value: _overflow,
        options: const {
          SfSegmentOverflow.scroll: '横向滚动',
          SfSegmentOverflow.menu: '折叠菜单',
        },
        onChanged: (v) => setState(() => _overflow = v),
      ),
    ] else
      ShowcaseChoice(
        label: '样式',
        property: 'style.preset',
        controlKey: const ValueKey('button-style'),
        value: _preset,
        options: {
          SfButtonPreset.primary: '主要',
          SfButtonPreset.secondary: '次要',
          SfButtonPreset.tonal: '柔和',
          if (!_floating) SfButtonPreset.outlined: '描边',
          if (!_floating) SfButtonPreset.borderless: '无边框',
          SfButtonPreset.transparent: '透明',
        },
        onChanged: (v) => setState(() {
          _preset = v;
          if (_icon) {
            _tone = v == SfButtonPreset.borderless
                ? SfActionTone.neutral
                : SfActionTone.primary;
          }
        }),
      ),
    ShowcaseChoice(
      label: '尺寸',
      property: 'style.size',
      value: _size,
      options: const {
        SfButtonSize.small: '小',
        SfButtonSize.medium: '中',
        SfButtonSize.large: '大',
      },
      onChanged: (v) => setState(() => _size = v),
    ),
    if (_button)
      ShowcaseChoice(
        label: '宽度',
        controlKey: const ValueKey('button-width'),
        value: _width,
        options: const {
          _Width.wrap: '自适应内容',
          _Width.medium: '中宽',
          _Width.large: '大宽',
          _Width.fill: '铺满容器',
        },
        onChanged: (v) => setState(() => _width = v),
      ),
    if (_button)
      ShowcaseChoice(
        label: '内容',
        property: 'label / leading / trailing / description',
        controlKey: const ValueKey('button-content'),
        value: _content,
        options: const {
          _Content.label: '纯文字',
          _Content.leading: '前置图标',
          _Content.trailing: '后置图标',
          _Content.description: '带描述',
        },
        onChanged: (v) => setState(() => _content = v),
      ),
    if (_button)
      ShowcaseToggle(
        label: '长文本',
        property: 'label',
        value: _long,
        onChanged: (v) => setState(() => _long = v),
      ),
    if (_floating)
      ShowcaseChoice(
        label: '位置',
        value: _position,
        options: {
          Alignment.centerLeft: '居左',
          Alignment.center: '居中',
          Alignment.centerRight: '居右',
        },
        onChanged: (v) => setState(() => _position = v),
      ),
  ];

  List<Widget> _appearanceControls() {
    final material = _finish == SfSurfaceFinish.auto ? _preset.finish : _finish;
    return [
      ShowcaseChoice(
        label: '色调',
        property: 'style.colors.tone',
        value: _tone,
        options: const {
          SfActionTone.primary: '主题色',
          SfActionTone.neutral: '中性',
          SfActionTone.danger: '危险',
        },
        onChanged: (v) => setState(() => _tone = v),
      ),
      ShowcaseChoice(
        label: '形状',
        property: 'style.shape',
        value: _shape,
        options: {
          _Shape.capsule: _icon ? '圆形' : '胶囊',
          _Shape.smooth: '连续圆角',
          _Shape.rounded: '普通圆角',
        },
        onChanged: (v) => setState(() => _shape = v),
      ),
      if (_segments)
        ShowcaseToggle(
          label: '强调选中项',
          property: 'style.colors',
          value: _accentIndicator,
          onChanged: (v) => setState(() => _accentIndicator = v),
        ),
      if (_floating)
        ShowcaseToggle(
          label: '悬浮阴影',
          property: 'style.elevation',
          value: _raised,
          onChanged: (v) => setState(() => _raised = v),
        ),
      ShowcaseChoice(
        label: '材质效果',
        property: 'style.material',
        controlKey: const ValueKey('button-material'),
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
      ShowcaseChoice(
        label: '预览背景',
        value: _previewBackground,
        options: const {
          ButtonBackground.dots: '点阵',
          ButtonBackground.card: '纯色',
          ButtonBackground.accent: '主题色',
          ButtonBackground.landscape: '风景图',
        },
        onChanged: (v) => setState(() => _background = v),
      ),
      if (material.supportsBlur && !MediaQuery.highContrastOf(context))
        ShowcaseToggle(
          label: '背景模糊',
          property: 'style.materialBackdrop',
          value: _blurEnabled,
          onChanged: (v) => setState(() => _blurEnabled = v),
        ),
    ];
  }

  List<Widget> _interactionControls() => [
    ShowcaseToggle(
      key: const ValueKey('playground-disabled'),
      label: '启用',
      property: _segments ? 'onChanged' : 'onPressed',
      value: _enabled,
      onChanged: (v) => setState(() => _enabled = v),
    ),
    if (_floating) ...[
      ShowcaseToggle(
        label: '显示',
        property: 'visible',
        value: _visible,
        onChanged: (v) => setState(() => _visible = v),
      ),
      ShowcaseToggle(
        label: '展开文字',
        property: 'extended',
        value: _extended,
        onChanged: (v) => setState(() => _extended = v),
      ),
    ],
    if (_icon)
      ShowcaseToggle(
        label: '选中',
        property: 'selected',
        value: _selected == 1,
        onChanged: (v) => setState(() => _selected = v ? 1 : 0),
      ),
    if (_button || _icon)
      ShowcaseToggle(
        key: const ValueKey('playground-loading'),
        label: '加载中',
        property: 'loading',
        value: _loading,
        onChanged: (v) => setState(() => _loading = v),
      ),
    if (_segments) ...[
      ShowcaseToggle(
        label: '拖动选择',
        property: 'dragEnabled',
        value: _drag,
        onChanged: (v) => setState(() => _drag = v),
      ),
      ShowcaseToggle(
        label: '触觉反馈',
        property: 'hapticFeedback',
        value: _haptic,
        onChanged: (v) => setState(() => _haptic = v),
      ),
    ] else
      ShowcaseToggle(
        label: '按压缩放',
        property: 'pressScaleEnabled',
        value: _pressScaleEnabled,
        onChanged: (v) => setState(() => _pressScaleEnabled = v),
      ),
  ];
}
