part of 'feedback_examples.dart';

class _StateViewPlayground extends StatefulWidget {
  const _StateViewPlayground();
  @override
  State<_StateViewPlayground> createState() => _StateViewPlaygroundState();
}

class _StateViewPlaygroundState extends State<_StateViewPlayground> {
  var kind = SfStateKind.empty;
  var size = SfStateViewSize.large;
  var graphic = SfStateGraphicStyle.auto;
  var layout = SfStateViewLayout.stacked;
  bool action = true, animated = true;
  @override
  Widget build(BuildContext context) {
    final button = action
        ? SfButton(
            label: '重新加载',
            style: SfButtonDefaults.inline,
            onPressed: () => showcaseMessage(context, '正在重新加载'),
          )
        : null;
    return _Panel(
      preview: switch (kind) {
        SfStateKind.empty => SfStateView.empty(
          title: '还没有内容',
          action: button,
          size: size,
          layout: layout,
          animated: animated,
          graphicStyle: graphic,
        ),
        SfStateKind.noResults => SfStateView.noResults(
          title: '没有匹配结果',
          action: button,
          size: size,
          layout: layout,
          animated: animated,
          graphicStyle: graphic,
        ),
        SfStateKind.error => SfStateView.error(
          title: '暂时无法加载',
          action: button,
          size: size,
          layout: layout,
          animated: animated,
          graphicStyle: graphic,
        ),
        SfStateKind.loading => SfStateView.loading(
          title: '加载中',
          size: size,
          layout: layout,
          animated: animated,
          graphicStyle: graphic,
        ),
        SfStateKind.custom => SfStateView.custom(
          title: '全部完成',
          action: button,
          icon: const Icon(Icons.task_alt_rounded),
          tone: SfStatusTone.success,
          size: size,
          layout: layout,
          animated: animated,
          graphicStyle: graphic,
        ),
      },
      controls: [
        _choice('状态', 'kind', kind, const {
          SfStateKind.empty: '空状态',
          SfStateKind.noResults: '无结果',
          SfStateKind.error: '错误',
          SfStateKind.loading: '加载',
          SfStateKind.custom: '自定义',
        }, (v) => setState(() => kind = v)),
        _choice('布局', 'layout', layout, const {
          SfStateViewLayout.stacked: '纵向',
          SfStateViewLayout.inline: '行内',
        }, (v) => setState(() => layout = v)),
        if (kind != SfStateKind.loading)
          _toggle('操作按钮', 'action', action, (v) => setState(() => action = v)),
        _toggle(
          '入场动画',
          'animated',
          animated,
          (v) => setState(() => animated = v),
        ),
      ],
      appearance: [
        _choice('尺寸', 'size', size, const {
          SfStateViewSize.auto: '自动',
          SfStateViewSize.small: '小',
          SfStateViewSize.medium: '中',
          SfStateViewSize.large: '大',
        }, (v) => setState(() => size = v)),
        if (kind != SfStateKind.loading)
          _choice('图形', 'graphicStyle', graphic, const {
            SfStateGraphicStyle.auto: '自动',
            SfStateGraphicStyle.none: '无',
            SfStateGraphicStyle.icon: '图标',
            SfStateGraphicStyle.decorated: '装饰图标',
            SfStateGraphicStyle.illustration: '插画',
          }, (v) => setState(() => graphic = v)),
      ],
    );
  }
}

class _StateViewExamples extends StatelessWidget {
  const _StateViewExamples();
  @override
  Widget build(BuildContext context) => const Column(
    children: [
      SfStateView.noResults(
        title: '没有找到相关内容',
        message: '可以换一个关键词试试。',
        graphicStyle: SfStateGraphicStyle.illustration,
      ),
      SfStateView.error(title: '加载失败', layout: SfStateViewLayout.inline),
    ],
  );
}
