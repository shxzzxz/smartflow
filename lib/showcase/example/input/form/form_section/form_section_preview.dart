part of '../form_examples.dart';

class _SectionPlayground extends StatefulWidget {
  const _SectionPlayground();
  @override
  State<_SectionPlayground> createState() => _SectionPlaygroundState();
}

class _SectionPlaygroundState extends State<_SectionPlayground> {
  final _form = GlobalKey<FormState>();
  var layout = SfFormLayout.horizontal;
  var variant = SfFormSectionVariant.filled;
  var divider = SfFormDivider.none;
  var material = SfSurfaceFinish.auto;
  var labelWidth = 92.0;
  var spacing = 4.0;
  var labelAlign = TextAlign.start;
  var contentAlignment = TextAlign.start;
  var enabled = true;
  var mixed = true;
  var notify = true;
  var period = '每月';
  var channel = '应用内';

  @override
  Widget build(BuildContext context) => _Panel(
    onPage: true,
    preview: Form(
      key: _form,
      child: SfFormSection(
        key: const ValueKey('form-section-preview'),
        title: '账单提醒',
        trailing: SfButton(
          label: '重置',
          style: SfButtonDefaults.inline,
          onPressed: () => _form.currentState!.reset(),
        ),
        layout: layout,
        labelWidth: labelWidth,
        labelAlign: labelAlign,
        contentAlignment: contentAlignment,
        spacing: spacing,
        enabled: enabled,
        variant: variant,
        divider: divider,
        style: SfFormSectionStyle(material: material),
        children: [
          SfTextField(
            label: '名称',
            hintText: '输入提醒名称',
            requiredIndicator: true,
            validator: (text) =>
                (text?.trim().isEmpty ?? true) ? '请填写名称' : null,
            autovalidateMode: AutovalidateMode.onUserInteraction,
          ),
          SfSelectField<String>.menu(
            label: '重复',
            value: period,
            options: [
              for (final p in ['每周', '每月', '每年'])
                SfSelectOption(value: p, label: p),
            ],
            onChanged: (p) => setState(() => period = p),
          ),
          SfControlledFormField<String>(
            value: channel,
            onChanged: (next) => setState(() => channel = next!),
            builder: (context, value, error, change) => SfFormItem(
              label: '方式',
              errorText: error,
              child: SfChipGroup<String>.single(
                style: const SfChipStyle(size: SfChipSize.small),
                options: const [
                  SfChipOption(value: '应用内', label: '应用内'),
                  SfChipOption(value: '邮件', label: '邮件'),
                ],
                selected: value!,
                onChanged: change,
              ),
            ),
          ),
          SfFormItem.toggle(
            label: '启用提醒',
            value: notify,
            onChanged: (next) => setState(() => notify = next),
          ),
          SfTextField(
            label: '备注',
            hintText: '补充提醒内容',
            layout: mixed ? SfFormLayout.vertical : null,
            minLines: 2,
            maxLines: 4,
            maxLength: 60,
          ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.space8),
            child: SfButton(
              label: '校验表单',
              onPressed: enabled
                  ? () {
                      if (_form.currentState!.validate()) {
                        showcaseMessage(context, '校验通过');
                      }
                    }
                  : null,
            ),
          ),
        ],
      ),
    ),
    common: [
      _choice(
        '布局',
        'layout',
        layout,
        _layouts,
        (v) => setState(() => layout = v),
      ),
      _toggle('备注独占一行', 'item.layout', mixed, (v) => setState(() => mixed = v)),
      _choice('分隔线', 'divider', divider, const {
        SfFormDivider.none: '隐藏',
        SfFormDivider.inset: '缩进',
        SfFormDivider.full: '通栏',
      }, (v) => setState(() => divider = v)),
      ShowcaseSlider(
        label: '标签宽度',
        property: 'labelWidth',
        value: labelWidth,
        min: 64,
        max: 128,
        onChanged: (v) => setState(() => labelWidth = v),
      ),
    ],
    appearance: [
      _choice('样式', 'variant', variant, const {
        SfFormSectionVariant.filled: '填充',
        SfFormSectionVariant.outlined: '描边',
        SfFormSectionVariant.plain: '无底色',
      }, (v) => setState(() => variant = v)),
      _choice('材质', 'style.material', material, const {
        SfSurfaceFinish.auto: '自动',
        SfSurfaceFinish.flat: '平面',
        SfSurfaceFinish.soft: '柔光',
        SfSurfaceFinish.translucent: '半透明',
        SfSurfaceFinish.frosted: '磨砂',
        SfSurfaceFinish.glass: '玻璃',
      }, (v) => setState(() => material = v)),
      ShowcaseSlider(
        label: '行距',
        property: 'spacing',
        value: spacing,
        max: 20,
        onChanged: (v) => setState(() => spacing = v),
      ),
      _choice(
        '标签对齐',
        'labelAlign',
        labelAlign,
        _alignments,
        (v) => setState(() => labelAlign = v),
      ),
      _choice(
        '内容对齐',
        'contentAlignment',
        contentAlignment,
        _alignments,
        (v) => setState(() => contentAlignment = v),
      ),
    ],
    behavior: [
      _toggle('启用分组', 'enabled', enabled, (v) => setState(() => enabled = v)),
    ],
  );
}

class _SectionExamples extends StatelessWidget {
  const _SectionExamples();
  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.space16,
    children: [
      for (final entry in const {
        SfFormSectionVariant.filled: '填充',
        SfFormSectionVariant.outlined: '描边',
        SfFormSectionVariant.plain: '无底色',
      }.entries)
        SfFormSection(
          title: entry.value,
          variant: entry.key,
          divider: SfFormDivider.inset,
          children: const [
            SfFormItem.value(label: '名称', value: '日常账本'),
            SfFormItem.value(label: '币种', value: '人民币'),
          ],
        ),
    ],
  );
}
