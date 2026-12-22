part of '../form_examples.dart';

class _TextPlayground extends StatefulWidget {
  const _TextPlayground();
  @override
  State<_TextPlayground> createState() => _TextPlaygroundState();
}

class _TextPlaygroundState extends State<_TextPlayground> {
  var layout = SfFormLayout.horizontal;
  var size = SfFieldSize.medium;
  var variant = SfFieldVariant.auto;
  var clear = SfClearButtonMode.focused;
  var enabled = true;
  var readOnly = false;
  var multiline = false;
  var label = true;
  var counter = true;
  var error = false;
  @override
  Widget build(BuildContext context) => _Panel(
    preview: SfTextField(
      label: label ? '备注' : null,
      layout: layout,
      size: size,
      variant: variant,
      enabled: enabled,
      readOnly: readOnly,
      hintText: '添加备注',
      clearButtonMode: clear,
      minLines: multiline ? 3 : 1,
      maxLines: multiline ? 6 : 1,
      maxLength: 60,
      showCounter: counter,
      errorText: error ? '请填写备注' : null,
    ),
    common: [
      _toggle('显示标签', 'label', label, (v) => setState(() => label = v)),
      _choice(
        '布局',
        'layout',
        layout,
        _layouts,
        (v) => setState(() => layout = v),
      ),
      _toggle(
        '多行输入',
        'maxLines',
        multiline,
        (v) => setState(() => multiline = v),
      ),
      _toggle(
        '字数统计',
        'showCounter',
        counter,
        (v) => setState(() => counter = v),
      ),
    ],
    appearance: [
      _choice(
        '样式',
        'variant',
        variant,
        _fieldVariants,
        (v) => setState(() => variant = v),
      ),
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
      _toggle('启用', 'enabled', enabled, (v) => setState(() => enabled = v)),
      _toggle('只读', 'readOnly', readOnly, (v) => setState(() => readOnly = v)),
      _toggle('显示错误', 'errorText', error, (v) => setState(() => error = v)),
    ],
  );
}

class _TextExamples extends StatelessWidget {
  const _TextExamples();
  @override
  Widget build(BuildContext context) => SfFormSection(
    variant: SfFormSectionVariant.plain,
    spacing: AppSpacing.space12,
    children: [
      SfTextField(
        hintText: '输入账户名称',
        prefix: const Icon(Icons.wallet_outlined, size: AppSpacing.space20),
      ),
      SfTextField.integer(
        label: '提前提醒',
        initialValue: '3',
        suffix: const Text('天'),
      ),
      SfTextField.password(label: '访问密码', hintText: '输入密码'),
      SfTextField(
        label: '补充说明',
        layout: SfFormLayout.vertical,
        variant: SfFieldVariant.outlined,
        minLines: 3,
        maxLines: 6,
        maxLength: 100,
        hintText: '输入多行内容',
      ),
    ],
  );
}
