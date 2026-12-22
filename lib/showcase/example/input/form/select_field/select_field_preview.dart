part of '../form_examples.dart';

const _groups = <SfSelectOption<String?>>[
  SfSelectOption(value: null, label: '未分组'),
  SfSelectOption(value: 'life', label: '日常生活'),
  SfSelectOption(value: 'work', label: '工作'),
];

class _SelectPlayground extends StatefulWidget {
  const _SelectPlayground();
  @override
  State<_SelectPlayground> createState() => _SelectPlaygroundState();
}

class _SelectPlaygroundState extends State<_SelectPlayground> {
  var layout = SfFormLayout.horizontal;
  var size = SfFieldSize.medium;
  var variant = SfFieldVariant.auto;
  var align = TextAlign.end;
  var enabled = true;
  var indicator = true;
  var clearable = false;
  String? group = 'life';
  @override
  Widget build(BuildContext context) => _Panel(
    preview: SfSelectField<String?>.menu(
      label: '账户分组',
      value: group,
      layout: layout,
      size: size,
      variant: variant,
      enabled: enabled,
      clearable: clearable,
      showIndicator: indicator,
      contentAlignment: align,
      options: _groups,
      onChanged: (v) => setState(() => group = v),
    ),
    common: [
      _choice(
        '布局',
        'layout',
        layout,
        _layouts,
        (v) => setState(() => layout = v),
      ),
      _choice(
        '内容对齐',
        'contentAlignment',
        align,
        _alignments,
        (v) => setState(() => align = v),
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
      _toggle(
        '指示箭头',
        'showIndicator',
        indicator,
        (v) => setState(() => indicator = v),
      ),
    ],
    behavior: [
      _toggle('启用', 'enabled', enabled, (v) => setState(() => enabled = v)),
      _toggle(
        '允许清空',
        'clearable',
        clearable,
        (v) => setState(() => clearable = v),
      ),
    ],
  );
}

class _SelectExamples extends StatefulWidget {
  const _SelectExamples();
  @override
  State<_SelectExamples> createState() => _SelectExamplesState();
}

class _SelectExamplesState extends State<_SelectExamples> {
  DateTime? date;
  String? group;
  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.space12,
    children: [
      SfSelectField<String?>.menu(
        label: '分组',
        value: group,
        options: _groups,
        onChanged: (v) => setState(() => group = v),
      ),
      SfSelectField<DateTime>.picker(
        label: '提醒日期',
        layout: SfFormLayout.vertical,
        clearable: true,
        value: date,
        placeholder: '选择日期',
        valueText: date?.toIso8601String().split('T').first,
        onPick: (select) async {
          final picked = await showAppDatePicker(
            context: context,
            initialDate: date ?? DateTime.now(),
          );
          if (picked != null && mounted) select(picked);
        },
        onChanged: (v) => setState(() => date = v),
      ),
    ],
  );
}
