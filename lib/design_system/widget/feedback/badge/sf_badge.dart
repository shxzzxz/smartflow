import 'package:flutter/material.dart';
import '../../../token/motion.dart';
import '../../../token/radius.dart';
import '../../../token/typography.dart';
import '../feedback_transition.dart';
import '../sf_status_tone.dart';

enum SfBadgeSize {
  small(6, 14, AppTypography.fontSizeTiny),
  medium(8, 16, AppTypography.fontSizeCompact),
  large(10, 20, AppTypography.fontSizeSmCompact);

  const SfBadgeSize(this.dot, this.height, this.fontSize);
  final double dot, height, fontSize;
}

class SfBadge extends StatelessWidget {
  const SfBadge.dot({
    super.key,
    this.child,
    this.visible = true,
    this.size = SfBadgeSize.medium,
    this.tone = SfStatusTone.danger,
    this.backgroundColor,
    this.foregroundColor,
    this.alignment = AlignmentDirectional.topEnd,
    this.offset = Offset.zero,
    this.outlined = false,
    this.outlineColor,
    this.animated = true,
    this.semanticsLabel,
    this.pulse = false,
  }) : label = null,
       count = null,
       maxCount = 99,
       showZero = false;
  const SfBadge.count({
    super.key,
    this.child,
    this.visible = true,
    this.size = SfBadgeSize.medium,
    this.tone = SfStatusTone.danger,
    this.backgroundColor,
    this.foregroundColor,
    this.alignment = AlignmentDirectional.topEnd,
    this.offset = Offset.zero,
    this.outlined = false,
    this.outlineColor,
    this.animated = true,
    this.semanticsLabel,
    required int this.count,
    this.maxCount = 99,
    this.showZero = false,
  }) : assert(count >= 0),
       assert(maxCount > 0),
       label = null,
       pulse = false;
  const SfBadge.label({
    super.key,
    this.child,
    this.visible = true,
    this.size = SfBadgeSize.medium,
    this.tone = SfStatusTone.danger,
    this.backgroundColor,
    this.foregroundColor,
    this.alignment = AlignmentDirectional.topEnd,
    this.offset = Offset.zero,
    this.outlined = false,
    this.outlineColor,
    this.animated = true,
    this.semanticsLabel,
    required String this.label,
  }) : count = null,
       maxCount = 99,
       showZero = false,
       pulse = false;
  final Widget? child;
  final bool visible, outlined, animated, pulse, showZero;
  final SfBadgeSize size;
  final SfStatusTone tone;
  final Color? backgroundColor, foregroundColor, outlineColor;
  final AlignmentGeometry alignment;
  final Offset offset;
  final String? semanticsLabel, label;
  final int? count;
  final int maxCount;
  @override
  Widget build(BuildContext context) {
    final enabled = animated && !MediaQuery.disableAnimationsOf(context);
    final duration = enabled ? AppMotion.durationStandard : Duration.zero;
    final fill = backgroundColor ?? sfStatusToneColor(context, tone);
    final number = count;
    final text = number == null
        ? label
        : (number > maxCount ? '$maxCount+' : '$number');
    final height = text == null ? size.dot : size.height;
    final show = visible && (number != 0 || showZero);
    final badge = Semantics(
      label: semanticsLabel ?? number?.toString() ?? label ?? '有新消息',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: duration,
        curve: AppMotion.dialogDecelerate,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.radiusFull),
          border: outlined
              ? Border.all(
                  color: outlineColor ?? Theme.of(context).colorScheme.surface,
                  width: 1.5,
                  strokeAlign: BorderSide.strokeAlignOutside,
                )
              : null,
        ),
        constraints: BoxConstraints(minWidth: height, minHeight: height),
        child: text == null
            ? SizedBox.square(
                dimension: height,
                child: enabled && pulse ? _Pulse(color: fill) : null,
              )
            : Padding(
                padding: EdgeInsets.symmetric(horizontal: height * .2),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: _RollingText(
                    text: text,
                    count: number,
                    animated: enabled,
                    style: TextStyle(
                      color: foregroundColor ?? contrastingInk(fill),
                      fontSize: size.fontSize,
                      fontWeight: AppTypography.titleWeight,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
      ),
    );
    final marker = IgnorePointer(
      child: !enabled
          ? (show ? badge : const SizedBox.shrink())
          : AnimatedSwitcher(
              duration: duration,
              reverseDuration: AppMotion.durationFast,
              transitionBuilder: _appear,
              child: show ? badge : null,
            ),
    );
    if (child == null) return marker;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child!,
        Positioned.fill(
          child: CustomSingleChildLayout(
            delegate: _Anchor(
              alignment.resolve(Directionality.of(context)),
              offset,
            ),
            child: marker,
          ),
        ),
      ],
    );
  }

  static Widget _appear(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: animation.drive(CurveTween(curve: AppMotion.bottomSpring)),
          child: child,
        ),
      );
}

class _Anchor extends SingleChildLayoutDelegate {
  const _Anchor(this.alignment, this.offset);
  final Alignment alignment;
  final Offset offset;
  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      const BoxConstraints();
  @override
  Offset getPositionForChild(Size size, Size childSize) =>
      alignment.alongSize(size) + offset - childSize.center(Offset.zero);
  @override
  bool shouldRelayout(_Anchor old) =>
      alignment != old.alignment || offset != old.offset;
}

class _RollingText extends StatefulWidget {
  const _RollingText({
    required this.text,
    required this.count,
    required this.style,
    required this.animated,
  });
  final String text;
  final int? count;
  final TextStyle style;
  final bool animated;
  @override
  State<_RollingText> createState() => _RollingTextState();
}

class _RollingTextState extends State<_RollingText> {
  double slide = 0;
  @override
  void didUpdateWidget(_RollingText old) {
    super.didUpdateWidget(old);
    if (widget.text != old.text) {
      slide = widget.count == null
          ? 0
          : widget.count! > (old.count ?? 0)
          ? .6
          : -.6;
    }
  }

  @override
  Widget build(BuildContext context) => ClipRect(
    child: FeedbackTransition(
      enabled: widget.animated,
      slide: slide,
      child: Text(
        widget.text,
        key: ValueKey(widget.text),
        style: widget.style,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    ),
  );
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.color});
  final Color color;
  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();
  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _clock,
    builder: (_, child) {
      final t = Curves.easeOut.transform(_clock.value);
      return Transform.scale(
        scale: 1 + 1.5 * t,
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.color.withValues(alpha: .55 * (1 - t)),
            ),
          ),
        ),
      );
    },
  );
}
