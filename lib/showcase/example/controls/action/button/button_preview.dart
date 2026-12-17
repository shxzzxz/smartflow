import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';

import '../button_preview_layout.dart';
import '../button_stage.dart';

class ButtonPreview extends StatelessWidget {
  const ButtonPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: _buttons(context),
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

  List<Widget> _buttons(BuildContext context) {
    void notify() => showcaseMessage(context, '已触发操作');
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
      onPressed: notify,
    );
    return [
      buttonGroup('按钮样式', [
        _pair(
          SfButton(label: '次要按钮', style: secondary, onPressed: notify),
          SfButton(label: '主要按钮', onPressed: notify),
        ),
        _pair(
          SfButton(
            label: '柔和按钮',
            style: const SfButtonStyle.tonal(),
            onPressed: notify,
          ),
          SfButton(
            label: '描边按钮',
            style: const SfButtonStyle.outlined(),
            onPressed: notify,
          ),
        ),
        _pair(
          SfButton(
            label: '无边框按钮',
            style: const SfButtonStyle.borderless(),
            onPressed: notify,
          ),
          SfButton(
            label: '刷新',
            leading: const Icon(Icons.refresh_rounded),
            style: SfButtonDefaults.inline,
            onPressed: () => showcaseMessage(context, '行内操作已触发'),
          ),
        ),
      ]),
      buttonGroup('按钮状态', [
        _pair(
          SfButton(label: '取消', style: secondary, onPressed: notify),
          SfButton(label: '保存', onPressed: notify),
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
      buttonGroup('按钮尺寸', [
        buttonRow([
          for (final size in SfButtonSize.values)
            SfButton(
              label: const ['小号', '中号', '大号'][size.index],
              style: SfButtonStyle.primary(size: size),
              onPressed: notify,
            ),
        ]),
        SfButton(label: '铺满容器', onPressed: notify),
      ]),
      buttonGroup('表面材质', [
        _pair(
          sample('平面', SfSurfaceFinish.flat),
          sample('轻质感', SfSurfaceFinish.soft),
        ),
        _pair(
          sample('磨砂', SfSurfaceFinish.frosted),
          sample('玻璃', SfSurfaceFinish.glass),
        ),
      ]),
      buttonGroup('彩色背景', [
        buttonRow([
          SfButton(
            label: '小按钮',
            style: const SfButtonStyle.secondary(size: small),
            onPressed: notify,
          ),
          SfButton(
            label: '透明按钮',
            style: const SfButtonStyle.transparent(size: small),
            onPressed: notify,
          ),
        ]),
      ], background: ButtonBackground.accent),
      buttonGroup('背景模糊对比', [
        _pair(
          sample('半透明', SfSurfaceFinish.glass, backdrop: false, overlay: true),
          SfButton(label: '背景模糊', style: transparent, onPressed: notify),
        ),
        _pair(
          sample('磨砂材质', SfSurfaceFinish.frosted, overlay: true),
          sample('玻璃材质', SfSurfaceFinish.glass, overlay: true),
        ),
      ], background: ButtonBackground.landscape),
      buttonGroup('图标与描述', [
        _pair(
          SfButton(
            label: '添加',
            leading: const Icon(Icons.add_rounded),
            style: secondary,
            onPressed: notify,
          ),
          SfButton(
            label: '分享',
            trailing: const Icon(Icons.ios_share_rounded),
            onPressed: notify,
          ),
        ),
        _pair(
          SfButton(
            label: '稍后提醒',
            description: '明天再说',
            style: secondary,
            onPressed: notify,
          ),
          SfButton(label: '立即更新', description: '约需 2 分钟', onPressed: notify),
        ),
      ]),
      buttonGroup('按压反馈', [
        _pair(
          SfButton(label: '仅变色', pressScaleEnabled: false, onPressed: notify),
          SfButton(label: '按压缩放', onPressed: notify),
        ),
      ]),
      buttonGroup('危险操作', [
        _pair(
          SfButton(label: '保留', style: secondary, onPressed: notify),
          SfButton(
            label: '确认删除',
            style: const SfButtonStyle.primary(colors: SfButtonDefaults.danger),
            onPressed: notify,
          ),
        ),
        _pair(
          SfButton(
            label: '柔和警示',
            style: const SfButtonStyle.tonal(colors: SfButtonDefaults.danger),
            onPressed: notify,
          ),
          SfButton(
            label: '描边警示',
            style: const SfButtonStyle.outlined(
              colors: SfButtonDefaults.danger,
            ),
            onPressed: notify,
          ),
        ),
      ]),
    ];
  }
}
