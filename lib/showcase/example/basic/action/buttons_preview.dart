import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/layout/app_section_header.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import 'button_stage.dart';

class ButtonsPreview extends StatefulWidget {
  const ButtonsPreview({super.key, required this.family});
  final SfButtonFamily family;
  @override
  State<ButtonsPreview> createState() => _ButtonsPreviewState();
}

class _ButtonsPreviewState extends State<ButtonsPreview> {
  bool _extended = true;
  bool _starred = false;
  bool _visible = true;
  final _selected = <SfSegmentLayout, int>{};

  void _notify() => showcaseMessage(context, '已触发操作');

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: switch (widget.family) {
      SfButtonFamily.button => _buttons(),
      SfButtonFamily.icon => _icons(),
      SfButtonFamily.floating => _floating(),
      SfButtonFamily.segmented => _segments(),
    },
  );

  Widget _group(
    String title,
    List<Widget> rows, {
    ButtonBackground background = ButtonBackground.card,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space8,
    children: [
      AppSectionHeader(title: title),
      ButtonStage(
        background: background,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space12,
          children: rows,
        ),
      ),
    ],
  );

  Widget _pair(Widget first, Widget second) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < MediaQuery.textScalerOf(context).scale(240)) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.space12,
          children: [first, second],
        );
      }
      return Row(
        spacing: AppSpacing.space12,
        children: [
          Expanded(child: first),
          Expanded(child: second),
        ],
      );
    },
  );

  Widget _row(List<Widget> children) => Wrap(
    alignment: WrapAlignment.spaceEvenly,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: AppSpacing.space8,
    runSpacing: AppSpacing.space12,
    children: children,
  );

  List<Widget> _buttons() {
    const secondary = SfButtonStyle.secondary();
    const transparent = SfButtonStyle.transparent();
    const small = SfButtonSize.small;
    Widget sample(
      String label,
      SfSurfaceFinish material, {
      bool overlay = false,
      bool backdrop = true,
    }) => SfButton(
      label: label,
      style: SfButtonStyle(
        preset: overlay ? SfButtonPreset.transparent : SfButtonPreset.primary,
        material: material,
        materialBackdrop: backdrop,
      ),
      onPressed: _notify,
    );
    return [
      _group('按钮样式', [
        _pair(
          SfButton(label: '次要按钮', style: secondary, onPressed: _notify),
          SfButton(label: '主要按钮', onPressed: _notify),
        ),
        _pair(
          SfButton(
            label: '柔和按钮',
            style: const SfButtonStyle.tonal(),
            onPressed: _notify,
          ),
          SfButton(
            label: '描边按钮',
            style: const SfButtonStyle.outlined(),
            onPressed: _notify,
          ),
        ),
        _pair(
          SfButton(
            label: '无边框按钮',
            style: const SfButtonStyle.borderless(),
            onPressed: _notify,
          ),
          SfButton(
            label: '刷新',
            leading: const Icon(Icons.refresh_rounded),
            style: SfButtonDefaults.inline,
            onPressed: () => showcaseMessage(context, '行内操作已触发'),
          ),
        ),
      ]),
      _group('按钮状态', [
        _pair(
          SfButton(label: '取消', style: secondary, onPressed: _notify),
          SfButton(label: '保存', onPressed: _notify),
        ),
        _pair(
          const SfButton(label: '禁用', style: secondary, onPressed: null),
          const SfButton(label: '禁用', onPressed: null),
        ),
        _pair(
          const SfButton(
            label: '加载中',
            style: secondary,
            loading: true,
            onPressed: null,
          ),
          const SfButton(label: '提交中', loading: true, onPressed: null),
        ),
      ]),
      _group('按钮尺寸', [
        _row([
          for (final size in SfButtonSize.values)
            SfButton(
              label: const ['小号', '中号', '大号'][size.index],
              style: SfButtonStyle.primary(size: size),
              onPressed: _notify,
            ),
        ]),
        SfButton(label: '铺满容器', onPressed: _notify),
      ]),
      _group('表面材质', [
        _pair(
          sample('平面', SfSurfaceFinish.flat),
          sample('轻质感', SfSurfaceFinish.soft),
        ),
        _pair(
          sample('磨砂', SfSurfaceFinish.frosted),
          sample('玻璃', SfSurfaceFinish.glass),
        ),
      ]),
      _group('彩色背景', [
        _row([
          SfButton(
            label: '小按钮',
            style: const SfButtonStyle.secondary(size: small),
            onPressed: _notify,
          ),
          SfButton(
            label: '透明按钮',
            style: const SfButtonStyle.transparent(size: small),
            onPressed: _notify,
          ),
        ]),
      ], background: ButtonBackground.accent),
      _group('背景模糊对比', [
        _pair(
          sample('半透明', SfSurfaceFinish.glass, backdrop: false, overlay: true),
          SfButton(label: '背景模糊', style: transparent, onPressed: _notify),
        ),
        _pair(
          sample('磨砂材质', SfSurfaceFinish.frosted, overlay: true),
          sample('玻璃材质', SfSurfaceFinish.glass, overlay: true),
        ),
      ], background: ButtonBackground.landscape),
      _group('图标与描述', [
        _pair(
          SfButton(
            label: '添加',
            leading: const Icon(Icons.add_rounded),
            style: secondary,
            onPressed: _notify,
          ),
          SfButton(
            label: '分享',
            trailing: const Icon(Icons.ios_share_rounded),
            onPressed: _notify,
          ),
        ),
        _pair(
          SfButton(
            label: '稍后提醒',
            description: '明天再说',
            style: secondary,
            onPressed: _notify,
          ),
          SfButton(label: '立即更新', description: '约需 2 分钟', onPressed: _notify),
        ),
      ]),
      _group('按压反馈', [
        _pair(
          SfButton(label: '仅变色', pressScaleEnabled: false, onPressed: _notify),
          SfButton(label: '按压缩放', onPressed: _notify),
        ),
      ]),
      _group('危险操作', [
        _pair(
          SfButton(label: '保留', style: secondary, onPressed: _notify),
          SfButton(
            label: '确认删除',
            style: const SfButtonStyle.primary(colors: SfButtonDefaults.danger),
            onPressed: _notify,
          ),
        ),
        _pair(
          SfButton(
            label: '柔和警示',
            style: const SfButtonStyle.tonal(colors: SfButtonDefaults.danger),
            onPressed: _notify,
          ),
          SfButton(
            label: '描边警示',
            style: const SfButtonStyle.outlined(
              colors: SfButtonDefaults.danger,
            ),
            onPressed: _notify,
          ),
        ),
      ]),
    ];
  }

  List<Widget> _icons() {
    Widget icon(SfButtonStyle style) => SfIconButton(
      tooltip: '添加',
      icon: const Icon(Icons.add_rounded),
      style: style,
      onPressed: _notify,
    );
    return [
      _group('图标样式', [
        _row([
          for (final preset in SfButtonPreset.values)
            if (preset != SfButtonPreset.transparent)
              icon(SfButtonStyle(preset: preset)),
        ]),
      ]),
      _group('尺寸对比', [
        _row([
          for (final size in SfButtonSize.values)
            icon(SfButtonStyle.primary(size: size)),
        ]),
      ]),
      _group('选中与状态', [
        _row([
          SfIconButton(
            icon: const Icon(Icons.star_outline_rounded),
            selectedIcon: const Icon(Icons.star_rounded),
            tooltip: '收藏',
            selected: _starred,
            onPressed: () => setState(() => _starred = !_starred),
          ),
          const SfIconButton(
            icon: Icon(Icons.edit_outlined),
            tooltip: '编辑',
            style: SfButtonStyle.secondary(),
            onPressed: null,
          ),
          const SfIconButton(
            icon: Icon(Icons.refresh),
            tooltip: '刷新',
            style: SfButtonStyle.primary(),
            loading: true,
            onPressed: null,
          ),
        ]),
      ]),
      _group('透明与玻璃', [
        _row([
          icon(const SfButtonStyle.transparent(material: SfSurfaceFinish.flat)),
          icon(const SfButtonStyle.transparent()),
          icon(
            const SfButtonStyle.transparent(cornerRadius: AppSpacing.space12),
          ),
        ]),
      ], background: ButtonBackground.landscape),
    ];
  }

  List<Widget> _floating() => [
    _group('尺寸对比', [
      _row([
        for (final size in SfButtonSize.values)
          SfFloatingActionButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: '新建',
            style: SfButtonStyle.primary(size: size),
            onPressed: _notify,
          ),
      ]),
    ]),
    _group('展开与收起', [
      _row([
        SfFloatingActionButton(
          icon: const Icon(Icons.edit_outlined),
          label: '新建记录',
          extended: _extended,
          style: const SfButtonStyle.secondary(),
          onPressed: () => setState(() => _extended = !_extended),
        ),
      ]),
    ]),
    _group('显隐过渡', [
      _row([
        SfButton(
          label: _visible ? '隐藏' : '显示',
          onPressed: () => setState(() => _visible = !_visible),
          style: const SfButtonStyle.borderless(),
        ),
        SfFloatingActionButton(
          visible: _visible,
          tooltip: '添加',
          icon: const Icon(Icons.add_rounded),
          onPressed: _notify,
        ),
      ]),
    ]),
    _group('玻璃表面', [
      _row([
        SfFloatingActionButton(
          icon: const Icon(Icons.add_rounded),
          label: '新建',
          style: const SfButtonStyle.transparent(),
          onPressed: _notify,
        ),
      ]),
    ], background: ButtonBackground.landscape),
  ];

  List<Widget> _segments() => [
    for (final layout in SfSegmentLayout.values)
      _group(
        switch (layout) {
          SfSegmentLayout.compact => '紧凑等宽',
          SfSegmentLayout.expanded => '等宽铺满',
          SfSegmentLayout.intrinsic => '按内容分配',
        },
        [
          Center(
            child: SfSegmentedButton<int>(
              segments: const [
                SfSegment(value: 0, label: '周'),
                SfSegment(value: 1, label: '月'),
                SfSegment(value: 2, label: '自定义'),
              ],
              layout: layout,
              selected: _selected[layout] ?? 0,
              onChanged: (v) => setState(() => _selected[layout] = v),
            ),
          ),
        ],
      ),
    _group('图标与禁用项', [
      SfSegmentedButton<int>(
        segments: const [
          SfSegment(value: 0, label: '列表', icon: Icons.list_rounded),
          SfSegment(value: 1, label: '网格', icon: Icons.grid_view_rounded),
          SfSegment(
            value: 2,
            label: '地图',
            icon: Icons.map_outlined,
            enabled: false,
          ),
        ],
        layout: SfSegmentLayout.expanded,
        style: const SfButtonStyle.tonal(
          size: SfButtonSize.large,
          material: SfSurfaceFinish.glass,
        ),
        selected: _grid,
        onChanged: (v) => setState(() => _grid = v),
      ),
    ], background: ButtonBackground.landscape),
  ];
  int _grid = 0;
}
