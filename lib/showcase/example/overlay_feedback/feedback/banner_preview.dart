part of 'feedback_examples.dart';

class _BannerPlayground extends StatefulWidget {
  const _BannerPlayground();
  @override
  State<_BannerPlayground> createState() => _BannerPlaygroundState();
}

class _BannerPlaygroundState extends State<_BannerPlayground> {
  var variant = SfBannerVariant.tonal;
  var placement = SfBannerActionPlacement.auto;
  var tone = SfStatusTone.info;
  var material = SfSurfaceFinish.auto;
  bool visible = true,
      close = true,
      icon = true,
      long = false,
      action = false,
      title = false,
      collapse = true;
  @override
  Widget build(BuildContext context) => _Panel(
    preview: Column(
      children: [
        SfBanner(
          message: long ? _long : _message,
          title: title ? '同步进度' : null,
          visible: visible,
          showIcon: icon,
          variant: variant,
          tone: tone,
          material: material,
          actionPlacement: placement,
          collapsedLines: collapse ? 1 : null,
          onClose: close ? () => setState(() => visible = false) : null,
          action: action
              ? SfButton(
                  label: '重试',
                  style: SfButtonDefaults.inline,
                  onPressed: () => showcaseMessage(context, '正在重试'),
                )
              : null,
        ),
        if (!visible)
          SfButton(
            label: '重新显示',
            onPressed: () => setState(() => visible = true),
          ),
      ],
    ),
    controls: [
      _toggle('标题', 'title', title, (v) => setState(() => title = v)),
      _toggle('长文案', 'message', long, (v) => setState(() => long = v)),
      if (long)
        _toggle(
          '折叠为一行',
          'collapsedLines',
          collapse,
          (v) => setState(() => collapse = v),
        ),
      _toggle('附加操作', 'action', action, (v) => setState(() => action = v)),
      if (action)
        _choice('操作位置', 'actionPlacement', placement, const {
          SfBannerActionPlacement.auto: '自动',
          SfBannerActionPlacement.trailing: '尾部',
          SfBannerActionPlacement.below: '下方',
        }, (v) => setState(() => placement = v)),
      _toggle('关闭按钮', 'onClose', close, (v) => setState(() => close = v)),
    ],
    appearance: [
      _choice('语义', 'tone', tone, _tones, (v) => setState(() => tone = v)),
      _choice('变体', 'variant', variant, const {
        SfBannerVariant.tonal: '柔和填充',
        SfBannerVariant.outlined: '描边',
        SfBannerVariant.plain: '无背景',
      }, (v) => setState(() => variant = v)),
      if (variant != SfBannerVariant.plain)
        _choice(
          '材质',
          'material',
          material,
          overlayMaterials,
          (v) => setState(() => material = v),
        ),
      _toggle('图标', 'showIcon', icon, (v) => setState(() => icon = v)),
    ],
  );
}

class _BannerExamples extends StatelessWidget {
  const _BannerExamples();
  @override
  Widget build(BuildContext context) => Column(
    spacing: 12,
    children: [
      const SfBanner(message: '操作成功的提示文案', tone: SfStatusTone.success),
      const SfBanner(
        message: '有内容尚未保存',
        variant: SfBannerVariant.outlined,
        tone: SfStatusTone.warning,
      ),
      const SfBanner(
        message: '操作失败的提示文案',
        variant: SfBannerVariant.plain,
        tone: SfStatusTone.danger,
      ),
      SfBanner(
        title: '同步暂停',
        message: _long,
        collapsedLines: 2,
        action: SfButton(
          label: '重新加载',
          style: SfButtonDefaults.inline,
          onPressed: () => showcaseMessage(context, '正在同步'),
        ),
      ),
    ],
  );
}
