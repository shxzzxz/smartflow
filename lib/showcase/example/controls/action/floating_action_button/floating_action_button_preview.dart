import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

import '../button_preview_layout.dart';

class FloatingActionButtonPreview extends StatefulWidget {
  const FloatingActionButtonPreview({super.key});

  @override
  State<FloatingActionButtonPreview> createState() =>
      _FloatingActionButtonPreviewState();
}

class _FloatingActionButtonPreviewState
    extends State<FloatingActionButtonPreview> {
  bool _extended = true;

  bool _visible = true;

  void _notify() => showcaseMessage(context, '已触发操作');

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: _floating(),
  );

  List<Widget> _floating() => [
    showcaseGroup('尺寸对比', [
      buttonRow([
        for (final size in SfButtonSize.values)
          SfFloatingActionButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: '新建',
            style: SfButtonStyle.primary(size: size),
            onPressed: _notify,
          ),
      ]),
    ]),
    showcaseGroup('展开与收起', [
      buttonRow([
        SfFloatingActionButton(
          icon: const Icon(Icons.edit_outlined),
          label: '新建记录',
          extended: _extended,
          style: const SfButtonStyle.secondary(),
          onPressed: () => setState(() => _extended = !_extended),
        ),
      ]),
    ]),
    showcaseGroup('显隐过渡', [
      buttonRow([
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
    showcaseGroup('玻璃表面', [
      buttonRow([
        SfFloatingActionButton(
          icon: const Icon(Icons.add_rounded),
          label: '新建',
          style: const SfButtonStyle.transparent(),
          onPressed: _notify,
        ),
      ]),
    ], background: ShowcaseBackground.landscape),
  ];
}
