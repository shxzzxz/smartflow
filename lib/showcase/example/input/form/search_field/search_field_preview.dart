part of '../form_examples.dart';

class _SearchPlayground extends StatefulWidget {
  const _SearchPlayground();
  @override
  State<_SearchPlayground> createState() => _SearchPlaygroundState();
}

class _SearchPlaygroundState extends State<_SearchPlayground> {
  var size = SfFieldSize.medium;
  var variant = SfFieldVariant.filled;
  var shape = SfSearchShape.pill;
  var clear = SfClearButtonMode.always;
  var cancel = SfCancelButtonMode.never;
  var enabled = true;
  var expand = true;
  var center = false;
  @override
  Widget build(BuildContext context) => _Panel(
    preview: SfSearchField(
      hintText: '搜索账单',
      size: size,
      variant: variant,
      shape: shape,
      enabled: enabled,
      expandOnFocus: expand,
      centered: center,
      clearButtonMode: clear,
      cancelButtonMode: cancel,
      onSubmitted: (query) {
        if (query.isNotEmpty) showcaseMessage(context, query);
      },
    ),
    common: [
      _toggle('提示居中', 'centered', center, (v) => setState(() => center = v)),
      _toggle(
        '聚焦展开',
        'expandOnFocus',
        expand,
        (v) => setState(() => expand = v),
      ),
    ],
    appearance: [
      _choice(
        '样式',
        'variant',
        variant,
        _variants,
        (v) => setState(() => variant = v),
      ),
      _choice('轮廓', 'shape', shape, const {
        SfSearchShape.pill: '胶囊',
        SfSearchShape.rounded: '圆角',
      }, (v) => setState(() => shape = v)),
      _choice('尺寸', 'size', size, _sizes, (v) => setState(() => size = v)),
    ],
    behavior: [
      _choice(
        '清空按钮',
        'clearButtonMode',
        clear,
        _clearModes,
        (v) => setState(() => clear = v),
      ),
      _choice('取消按钮', 'cancelButtonMode', cancel, const {
        SfCancelButtonMode.never: '隐藏',
        SfCancelButtonMode.focused: '聚焦时',
        SfCancelButtonMode.always: '常驻',
      }, (v) => setState(() => cancel = v)),
      _toggle('启用', 'enabled', enabled, (v) => setState(() => enabled = v)),
    ],
  );
}

class _SearchExamples extends StatelessWidget {
  const _SearchExamples();
  @override
  Widget build(BuildContext context) => const Column(
    spacing: AppSpacing.space12,
    children: [
      SfSearchField(
        hintText: '搜索名称或备注',
        centered: true,
        cancelButtonMode: SfCancelButtonMode.focused,
      ),
      SfSearchField(
        hintText: '搜索标签',
        shape: SfSearchShape.rounded,
        variant: SfFieldVariant.outlined,
        size: SfFieldSize.small,
      ),
      SfSearchField(initialValue: '日常', variant: SfFieldVariant.plain),
    ],
  );
}
