part of '../form_examples.dart';

class _ItemPlayground extends StatefulWidget {
  const _ItemPlayground();
  @override
  State<_ItemPlayground> createState() => _ItemPlaygroundState();
}

class _ItemPlaygroundState extends State<_ItemPlayground> {
  var layout = SfFormLayout.horizontal;
  var placement = SfSupportingPlacement.content;
  var align = TextAlign.end;
  var enabled = true;
  var required = false;
  var error = false;
  var leading = false;
  var indicator = true;
  @override
  Widget build(BuildContext context) => _Panel(
    preview: SfFormItem.value(
      label: '账本',
      value: '日常收支',
      layout: layout,
      enabled: enabled,
      requiredIndicator: required,
      showIndicator: indicator,
      contentAlignment: align,
      leading: leading
          ? const Icon(Icons.book_outlined, size: AppSpacing.space18)
          : null,
      supportingPlacement: placement,
      supportingText: '新建交易时默认使用',
      errorText: error ? '请选择可用的账本' : null,
      onTap: () => showcaseMessage(context, '已点击账本'),
    ),
    common: [
      _choice(
        '布局',
        'layout',
        layout,
        _layouts,
        (v) => setState(() => layout = v),
      ),
      _choice('说明位置', 'supportingPlacement', placement, const {
        SfSupportingPlacement.label: '标签下方',
        SfSupportingPlacement.content: '内容下方',
      }, (v) => setState(() => placement = v)),
      _toggle(
        '必填标记',
        'requiredIndicator',
        required,
        (v) => setState(() => required = v),
      ),
    ],
    appearance: [
      _choice(
        '内容对齐',
        'contentAlignment',
        align,
        _alignments,
        (v) => setState(() => align = v),
      ),
      _toggle('起始图标', 'leading', leading, (v) => setState(() => leading = v)),
      _toggle(
        '指示箭头',
        'showIndicator',
        indicator,
        (v) => setState(() => indicator = v),
      ),
    ],
    behavior: [
      _toggle('启用', 'enabled', enabled, (v) => setState(() => enabled = v)),
      _toggle('显示错误', 'errorText', error, (v) => setState(() => error = v)),
    ],
  );
}

class _ItemExamples extends StatefulWidget {
  const _ItemExamples();
  @override
  State<_ItemExamples> createState() => _ItemExamplesState();
}

class _ItemExamplesState extends State<_ItemExamples> {
  var notify = true;
  var period = 1;
  @override
  Widget build(BuildContext context) => SfFormSection(
    variant: SfFormSectionVariant.plain,
    divider: SfFormDivider.full,
    children: [
      const SfFormItem.value(label: '创建时间', value: '2026-06-01'),
      SfFormItem.toggle(
        label: '账单提醒',
        supportingText: '到期前一天通知我',
        value: notify,
        onChanged: (v) => setState(() => notify = v),
      ),
      SfFormItem(
        label: '统计周期',
        child: SfSegmentedButton<int>(
          segments: const [
            SfSegment(value: 0, label: '周'),
            SfSegment(value: 1, label: '月'),
            SfSegment(value: 2, label: '年'),
          ],
          selected: period,
          onChanged: (v) => setState(() => period = v),
        ),
      ),
    ],
  );
}
