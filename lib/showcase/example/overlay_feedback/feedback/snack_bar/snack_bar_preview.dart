part of '../feedback_examples.dart';

class _SnackBarPlayground extends StatefulWidget {
  const _SnackBarPlayground();
  @override
  State<_SnackBarPlayground> createState() => _SnackBarPlaygroundState();
}

class _SnackBarPlaygroundState extends State<_SnackBarPlayground> {
  var position = SfSnackBarPosition.bottom;
  var variant = SfSnackBarVariant.compact;
  var behavior = SfSnackBarBehavior.replace;
  var tone = SfStatusTone.success;
  var material = SfSurfaceFinish.auto;
  bool action = false, close = false, icon = true, swipe = true, long = false;
  double offset = 0, seconds = 3;
  @override
  Widget build(BuildContext context) => _Panel(
    preview: Center(
      child: SfButton(
        label: '显示消息',
        onPressed: () => showSfSnackBar(
          context: context,
          message: long ? _long : _message,
          variant: variant,
          tone: tone,
          position: position,
          behavior: behavior,
          showIcon: icon,
          material: material,
          showCloseIcon: close,
          dismissible: swipe,
          duration: Duration(seconds: seconds.round()),
          offset: Offset(0, offset),
          action: action
              ? SfSnackBarAction(
                  label: '撤销',
                  onPressed: () {
                    if (mounted) showcaseMessage(context, '已撤销');
                  },
                )
              : null,
        ),
      ),
    ),
    controls: [
      _choice('展示位置', 'position', position, const {
        SfSnackBarPosition.top: '顶部',
        SfSnackBarPosition.center: '居中',
        SfSnackBarPosition.bottom: '底部',
      }, (v) => setState(() => position = v)),
      _choice('形态', 'variant', variant, const {
        SfSnackBarVariant.compact: '紧凑',
        SfSnackBarVariant.expanded: '展开',
      }, (v) => setState(() => variant = v)),
      _toggle('长文案', 'message', long, (v) => setState(() => long = v)),
      _toggle('附加操作', 'action', action, (v) => setState(() => action = v)),
    ],
    appearance: [
      _choice('语义', 'tone', tone, _tones, (v) => setState(() => tone = v)),
      _choice(
        '材质',
        'material',
        material,
        overlayMaterials,
        (v) => setState(() => material = v),
      ),
      _toggle('图标', 'showIcon', icon, (v) => setState(() => icon = v)),
      ShowcaseSlider(
        label: '垂直偏移',
        property: 'offset.dy',
        min: -60,
        max: 60,
        value: offset,
        onChanged: (v) => setState(() => offset = v),
      ),
    ],
    behavior: [
      _choice('连续消息', 'behavior', behavior, const {
        SfSnackBarBehavior.replace: '替换',
        SfSnackBarBehavior.queue: '排队',
      }, (v) => setState(() => behavior = v)),
      _toggle('滑动关闭', 'dismissible', swipe, (v) => setState(() => swipe = v)),
      _toggle('关闭按钮', 'showCloseIcon', close, (v) => setState(() => close = v)),
      ShowcaseSlider(
        label: '停留时长',
        property: 'duration',
        min: 1,
        max: 10,
        value: seconds,
        unit: '秒',
        onChanged: (v) => setState(() => seconds = v),
      ),
    ],
  );
}

class _SnackBarExamples extends StatelessWidget {
  const _SnackBarExamples();
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      SfButton(
        label: '显示成功提示',
        style: const SfButtonStyle.tonal(),
        onPressed: () => showSfSnackBar(
          context: context,
          message: '操作成功',
          tone: SfStatusTone.success,
        ),
      ),
      SfButton(
        label: '顶部提醒',
        style: const SfButtonStyle.tonal(),
        onPressed: () => showSfSnackBar(
          context: context,
          message: '连接中断，请检查网络',
          tone: SfStatusTone.warning,
          position: SfSnackBarPosition.top,
          variant: SfSnackBarVariant.expanded,
          showCloseIcon: true,
        ),
      ),
      SfButton(
        label: '居中自定义',
        style: const SfButtonStyle.tonal(),
        onPressed: () => const SfSnackBar.custom(
          variant: SfSnackBarVariant.compact,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              SfProgressIndicator.dots(),
              Flexible(child: Text('正在保存')),
            ],
          ),
        ).show(context, position: SfSnackBarPosition.center),
      ),
    ],
  );
}
