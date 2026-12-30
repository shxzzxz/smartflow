import 'package:flutter/material.dart';

import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

import '../button_preview_layout.dart';

class ButtonPreview extends StatelessWidget {
  const ButtonPreview({super.key});

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space20,
    children: _buttons(context),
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
      showcaseGroup('按钮样式', [
        showcasePair(
          SfButton(label: '次要按钮', style: secondary, onPressed: notify),
          SfButton(label: '主要按钮', onPressed: notify),
        ),
        showcasePair(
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
        showcasePair(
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
      showcaseGroup('按钮状态', [
        showcasePair(
          SfButton(label: '取消', style: secondary, onPressed: notify),
          SfButton(label: '保存', onPressed: notify),
        ),
        showcasePair(
          const SfButton(label: '禁用', style: secondary, onPressed: null),
          const SfButton(label: '禁用', onPressed: null),
        ),
        showcasePair(
          const SfButton(
            label: '加载中',
            style: secondary,
            loading: true,
            onPressed: null,
          ),
          const SfButton(label: '提交中', loading: true, onPressed: null),
        ),
      ]),
      showcaseGroup('按钮尺寸', [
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
      showcaseGroup('表面材质', [
        showcasePair(
          sample('平面', SfSurfaceFinish.flat),
          sample('轻质感', SfSurfaceFinish.soft),
        ),
        showcasePair(
          sample('磨砂', SfSurfaceFinish.frosted),
          sample('玻璃', SfSurfaceFinish.glass),
        ),
      ]),
      showcaseGroup('彩色背景', [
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
      ], background: ShowcaseBackground.accent),
      showcaseGroup('背景模糊对比', [
        showcasePair(
          sample('半透明', SfSurfaceFinish.glass, backdrop: false, overlay: true),
          SfButton(label: '背景模糊', style: transparent, onPressed: notify),
        ),
        showcasePair(
          sample('磨砂材质', SfSurfaceFinish.frosted, overlay: true),
          sample('玻璃材质', SfSurfaceFinish.glass, overlay: true),
        ),
      ], background: ShowcaseBackground.landscape),
      showcaseGroup('图标与描述', [
        showcasePair(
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
        showcasePair(
          SfButton(
            label: '稍后提醒',
            description: '明天再说',
            style: secondary,
            onPressed: notify,
          ),
          SfButton(label: '立即更新', description: '约需 2 分钟', onPressed: notify),
        ),
      ]),
      showcaseGroup('按压反馈', [
        showcasePair(
          SfButton(label: '仅变色', pressScaleEnabled: false, onPressed: notify),
          SfButton(label: '按压缩放', onPressed: notify),
        ),
      ]),
      showcaseGroup('危险操作', [
        showcasePair(
          SfButton(label: '保留', style: secondary, onPressed: notify),
          SfButton(
            label: '确认删除',
            style: const SfButtonStyle.primary(colors: SfButtonDefaults.danger),
            onPressed: notify,
          ),
        ),
        showcasePair(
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
