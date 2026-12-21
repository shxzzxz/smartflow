part of 'feedback_examples.dart';

class _ProgressPlayground extends StatefulWidget {
  const _ProgressPlayground();
  @override
  State<_ProgressPlayground> createState() => _ProgressPlaygroundState();
}

class _ProgressPlaygroundState extends State<_ProgressPlayground> {
  var type = SfProgressType.linear;
  var size = SfProgressSize.medium;
  var tone = SfStatusTone.primary;
  var linear = SfLinearProgressAnimation.flow;
  var ring = SfCircularProgressAnimation.auto;
  bool busy = false, animate = true;
  double percent = 62;
  @override
  Widget build(BuildContext context) {
    final value = busy ? null : percent / 100;
    return _Panel(
      preview: SizedBox(
        height: 60,
        child: Center(
          child: switch (type) {
            SfProgressType.linear => SfProgressIndicator.linear(
              size: size,
              tone: tone,
              value: value,
              animateChanges: animate,
              animation: linear,
            ),
            SfProgressType.circular => SfProgressIndicator.circular(
              size: size,
              tone: tone,
              value: value,
              animateChanges: animate,
              animation: ring,
            ),
            SfProgressType.dots => SfProgressIndicator.dots(
              size: size,
              tone: tone,
            ),
          },
        ),
      ),
      controls: [
        _choice('形态', 'type', type, const {
          SfProgressType.linear: '线性',
          SfProgressType.circular: '环形',
          SfProgressType.dots: '三点',
        }, (v) => setState(() => type = v)),
        if (type != SfProgressType.dots) ...[
          _toggle(
            '不确定进度',
            'value == null',
            busy,
            (v) => setState(() => busy = v),
          ),
          if (!busy) ...[
            ShowcaseSlider(
              label: '进度',
              property: 'value',
              value: percent,
              max: 100,
              unit: '%',
              onChanged: (v) => setState(() => percent = v),
            ),
            _toggle(
              '进度过渡',
              'animateChanges',
              animate,
              (v) => setState(() => animate = v),
            ),
          ] else if (type == SfProgressType.linear)
            _choice('动效', 'animation', linear, const {
              SfLinearProgressAnimation.flow: '流动',
              SfLinearProgressAnimation.shimmer: '掠光',
            }, (v) => setState(() => linear = v))
          else
            _choice('动效', 'animation', ring, const {
              SfCircularProgressAnimation.auto: '自动',
              SfCircularProgressAnimation.rotate: '旋转',
              SfCircularProgressAnimation.stretch: '伸缩',
            }, (v) => setState(() => ring = v)),
        ],
      ],
      appearance: [
        _choice('尺寸', 'size', size, const {
          SfProgressSize.small: '小',
          SfProgressSize.medium: '中',
          SfProgressSize.large: '大',
        }, (v) => setState(() => size = v)),
        _choice('语义', 'tone', tone, _tones, (v) => setState(() => tone = v)),
      ],
    );
  }
}

class _ProgressExamples extends StatelessWidget {
  const _ProgressExamples();
  @override
  Widget build(BuildContext context) => Column(
    spacing: 20,
    children: [
      SfProgressIndicator.linear(
        value: .65,
        size: SfProgressSize.large,
        gradient: LinearGradient(
          colors: [
            Theme.of(context).colorScheme.primary,
            Theme.of(context).colorScheme.tertiary,
          ],
        ),
      ),
      const Wrap(
        spacing: 28,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SfProgressIndicator.circular(
            value: .65,
            size: SfProgressSize.large,
            child: Icon(Icons.pause_rounded, size: 18),
          ),
          SfProgressIndicator.circular(
            value: 1,
            tone: SfStatusTone.success,
            size: SfProgressSize.large,
            child: Icon(Icons.check_rounded, size: 18),
          ),
          SfProgressIndicator.dots(),
        ],
      ),
    ],
  );
}
