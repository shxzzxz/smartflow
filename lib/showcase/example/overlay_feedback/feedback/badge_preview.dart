part of 'feedback_examples.dart';

class _BadgePlayground extends StatefulWidget {
  const _BadgePlayground();
  @override
  State<_BadgePlayground> createState() => _BadgePlaygroundState();
}

class _BadgePlaygroundState extends State<_BadgePlayground> {
  var type = '计数';
  var size = SfBadgeSize.medium;
  var tone = SfStatusTone.danger;
  var count = 8.0;
  bool visible = true,
      attached = true,
      outlined = true,
      pulse = false,
      zero = false,
      animated = true;
  @override
  Widget build(BuildContext context) {
    final icon = attached
        ? const Icon(Icons.notifications_none_rounded, size: 32)
        : null;
    return _Panel(
      preview: Padding(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: switch (type) {
            '红点' => SfBadge.dot(
              tone: tone,
              size: size,
              visible: visible,
              outlined: outlined,
              animated: animated,
              pulse: pulse,
              child: icon,
            ),
            '计数' => SfBadge.count(
              tone: tone,
              size: size,
              visible: visible,
              outlined: outlined,
              animated: animated,
              count: count.round(),
              showZero: zero,
              child: icon,
            ),
            _ => SfBadge.label(
              tone: tone,
              size: size,
              visible: visible,
              outlined: outlined,
              animated: animated,
              label: '新',
              child: icon,
            ),
          },
        ),
      ),
      controls: [
        _choice('形态', 'type', type, const {
          '红点': '红点',
          '计数': '计数',
          '文字': '文字',
        }, (v) => setState(() => type = v)),
        if (type == '计数') ...[
          ShowcaseSlider(
            label: '计数',
            property: 'count',
            value: count,
            max: 120,
            unit: '',
            onChanged: (v) => setState(() => count = v),
          ),
          _toggle('显示零值', 'showZero', zero, (v) => setState(() => zero = v)),
        ],
        _toggle('锚定图标', 'child', attached, (v) => setState(() => attached = v)),
        _toggle('显示', 'visible', visible, (v) => setState(() => visible = v)),
        _toggle(
          '动画',
          'animated',
          animated,
          (v) => setState(() => animated = v),
        ),
        if (type == '红点' && animated)
          _toggle('脉冲', 'pulse', pulse, (v) => setState(() => pulse = v)),
      ],
      appearance: [
        _choice('尺寸', 'size', size, const {
          SfBadgeSize.small: '小',
          SfBadgeSize.medium: '中',
          SfBadgeSize.large: '大',
        }, (v) => setState(() => size = v)),
        _choice('语义', 'tone', tone, _tones, (v) => setState(() => tone = v)),
        _toggle(
          '描边',
          'outlined',
          outlined,
          (v) => setState(() => outlined = v),
        ),
      ],
    );
  }
}

class _BadgeExamples extends StatelessWidget {
  const _BadgeExamples();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(12),
    child: Wrap(
      spacing: 28,
      runSpacing: 20,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SfBadge.dot(child: Icon(Icons.mail_outline_rounded)),
        SfBadge.count(
          count: 123,
          outlined: true,
          child: Icon(Icons.chat_bubble_outline_rounded),
        ),
        SfBadge.label(label: '新功能', tone: SfStatusTone.primary),
        SfBadge.count(count: 0, showZero: true, tone: SfStatusTone.neutral),
      ],
    ),
  );
}
