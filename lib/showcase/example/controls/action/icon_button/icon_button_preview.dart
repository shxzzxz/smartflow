import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

import '../button_preview_layout.dart';

class IconButtonPreview extends StatefulWidget {
  const IconButtonPreview({super.key});

  @override
  State<IconButtonPreview> createState() => _IconButtonPreviewState();
}

class _IconButtonPreviewState extends State<IconButtonPreview> {
  bool _starred = false;

  void _notify() => showcaseMessage(context, '已触发操作');

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: _icons(),
  );

  List<Widget> _icons() {
    Widget icon(SfButtonStyle style) => SfIconButton(
      tooltip: '添加',
      icon: const Icon(Icons.add_rounded),
      style: style,
      onPressed: _notify,
    );
    return [
      showcaseGroup('图标样式', [
        buttonRow([
          for (final preset in SfButtonPreset.values)
            if (preset != SfButtonPreset.transparent)
              icon(SfButtonStyle(preset: preset)),
        ]),
      ]),
      showcaseGroup('尺寸对比', [
        buttonRow([
          for (final size in SfButtonSize.values)
            icon(SfButtonStyle.primary(size: size)),
        ]),
      ]),
      showcaseGroup('选中与状态', [
        buttonRow([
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
      showcaseGroup('透明与玻璃', [
        buttonRow([
          icon(const SfButtonStyle.transparent(material: SfSurfaceFinish.flat)),
          icon(const SfButtonStyle.transparent()),
          icon(
            const SfButtonStyle.transparent(cornerRadius: AppSpacing.space12),
          ),
        ]),
      ], background: ShowcaseBackground.landscape),
    ];
  }
}
