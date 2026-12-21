import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/scheduler.dart';
import '../sf_status_tone.dart';

enum SfProgressSize {
  small(2, 18, 2, 4),
  medium(4, 28, 3, 6),
  large(8, 40, 4, 8);

  const SfProgressSize(
    this.height,
    this.diameter,
    this.strokeWidth,
    this.dotSize,
  );
  final double height, diameter, strokeWidth, dotSize;
}

enum SfLinearProgressAnimation { flow, shimmer }

enum SfCircularProgressAnimation { auto, rotate, stretch }

enum SfProgressType { linear, circular, dots }

class SfProgressIndicator extends StatefulWidget {
  const SfProgressIndicator.linear({
    super.key,
    this.value,
    this.tone = SfStatusTone.primary,
    this.color,
    this.trackColor,
    this.size = SfProgressSize.medium,
    this.animateChanges = true,
    this.semanticsLabel,
    this.semanticsValue,
    this.height,
    this.cornerRadius,
    SfLinearProgressAnimation animation = SfLinearProgressAnimation.flow,
    this.gradient,
  }) : assert(value == null || value >= 0 && value <= 1),
       assert(height == null || height > 0),
       assert(cornerRadius == null || cornerRadius >= 0),
       type = SfProgressType.linear,
       linearAnimation = animation,
       circularAnimation = null,
       diameter = null,
       strokeWidth = null,
       child = null,
       dotSize = null,
       spacing = null;
  const SfProgressIndicator.circular({
    super.key,
    this.value,
    this.tone = SfStatusTone.primary,
    this.color,
    this.trackColor,
    this.size = SfProgressSize.medium,
    this.animateChanges = true,
    this.semanticsLabel,
    this.semanticsValue,
    this.diameter,
    this.strokeWidth,
    SfCircularProgressAnimation animation = SfCircularProgressAnimation.auto,
    this.child,
  }) : assert(value == null || value >= 0 && value <= 1),
       assert(diameter == null || diameter > 0),
       assert(strokeWidth == null || strokeWidth > 0),
       type = SfProgressType.circular,
       circularAnimation = animation,
       linearAnimation = null,
       height = null,
       cornerRadius = null,
       gradient = null,
       dotSize = null,
       spacing = null;
  const SfProgressIndicator.dots({
    super.key,
    this.tone = SfStatusTone.primary,
    this.color,
    this.size = SfProgressSize.medium,
    this.semanticsLabel,
    this.semanticsValue,
    this.dotSize,
    this.spacing,
  }) : assert(dotSize == null || dotSize > 0),
       assert(spacing == null || spacing >= 0),
       type = SfProgressType.dots,
       value = null,
       trackColor = null,
       animateChanges = false,
       linearAnimation = null,
       circularAnimation = null,
       diameter = null,
       strokeWidth = null,
       child = null,
       height = null,
       cornerRadius = null,
       gradient = null;
  final SfProgressType type;
  final double? value,
      height,
      cornerRadius,
      diameter,
      strokeWidth,
      dotSize,
      spacing;
  final SfStatusTone tone;
  final Color? color, trackColor;
  final SfProgressSize size;
  final bool animateChanges;
  final String? semanticsLabel, semanticsValue;
  final SfLinearProgressAnimation? linearAnimation;
  final SfCircularProgressAnimation? circularAnimation;
  final Gradient? gradient;
  final Widget? child;
  @override
  State<SfProgressIndicator> createState() => _ProgressState();
}

class _ProgressState extends State<SfProgressIndicator>
    with SingleTickerProviderStateMixin {
  late final _position = AnimationController(
    vsync: this,
    value: widget.value ?? 0,
  );
  bool _reduce = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(SfProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.animateChanges != widget.animateChanges ||
        oldWidget.type != widget.type) {
      _sync(follow: oldWidget.value != null && oldWidget.type == widget.type);
    }
  }

  void _sync({bool follow = false}) {
    final target = widget.value;
    if (target == null) {
      if (_reduce) {
        _position.value = .32;
      } else if (!_position.isAnimating || follow) {
        _position.repeat(period: const Duration(milliseconds: 1200));
      }
    } else if (!follow || _reduce || !widget.animateChanges) {
      _position.value = target;
    } else {
      // Preserve forward momentum, but discard velocity pointing away from the
      // new target or large enough to overshoot a critically damped spring.
      final distance = target - _position.value;
      final velocity = distance == 0
          ? 0.0
          : distance * (_position.velocity / distance).clamp(0, 22);
      _position.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 484, damping: 44),
          _position.value,
          target,
          velocity,
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = widget.color ?? sfStatusToneColor(context, widget.tone);
    final dot = widget.dotSize ?? widget.size.dotSize;
    final diameter = widget.diameter ?? widget.size.diameter;
    final dimensions = switch (widget.type) {
      SfProgressType.linear => Size(
        double.infinity,
        widget.height ?? widget.size.height,
      ),
      SfProgressType.circular => Size.square(diameter),
      SfProgressType.dots => Size(
        dot * 3 + 2 * (widget.spacing ?? dot * .7),
        dot * 2.2,
      ),
    };
    return Semantics(
      label: widget.semanticsLabel ?? (widget.value == null ? '加载中' : null),
      value:
          widget.semanticsValue ??
          (widget.value == null ? null : '${(widget.value! * 100).round()}%'),
      child: RepaintBoundary(
        child: SizedBox.fromSize(
          size: dimensions,
          child: CustomPaint(
            painter: _ProgressPainter(
              widget,
              _position,
              ink,
              _reduce,
              Directionality.of(context),
            ),
            child: widget.child == null ? null : Center(child: widget.child),
          ),
        ),
      ),
    );
  }
}

class _ProgressPainter extends CustomPainter {
  _ProgressPainter(
    this.config,
    this.position,
    this.ink,
    this.reduced,
    this.direction,
  ) : super(repaint: position);
  final SfProgressIndicator config;
  final Animation<double> position;
  final Color ink;
  final bool reduced;
  final TextDirection direction;
  double get phase => reduced
      ? .32
      : (SchedulerBinding.instance.currentFrameTimeStamp.inMicroseconds %
                1200000) /
            1200000;
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final track = config.trackColor ?? ink.withValues(alpha: .14);
    final center = size.center(Offset.zero);
    final value = config.value == null ? null : position.value;
    final t = value == null ? phase : 0.0;
    switch (config.type) {
      case SfProgressType.linear:
        canvas.save();
        if (direction == TextDirection.rtl) {
          canvas.translate(size.width, 0);
          canvas.scale(-1, 1);
        }
        final radius = Radius.circular(config.cornerRadius ?? size.height / 2);
        final rect = Offset.zero & size;
        final rail = RRect.fromRectAndRadius(rect, radius);
        canvas.drawRRect(rail, Paint()..color = track);
        canvas.clipRRect(rail);
        final brush = Paint()
          ..color = ink
          ..shader = config.gradient?.createShader(rect);
        if (value != null) {
          if (value > 0) {
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTWH(0, 0, size.width * value, size.height),
                radius,
              ),
              brush,
            );
          }
        } else if (config.linearAnimation ==
            SfLinearProgressAnimation.shimmer) {
          final glow = Rect.fromLTWH(
            (2 * t - 1) * size.width,
            0,
            size.width,
            size.height,
          );
          brush.shader = LinearGradient(
            colors: [ink.withValues(alpha: 0), ink, ink.withValues(alpha: 0)],
          ).createShader(glow);
          canvas.drawRect(glow, brush);
        } else {
          for (final p in [t, (t + .5) % 1]) {
            // A pair of staggered capsules always leaves part of the track visible.
            final head = 1.36 * p;
            final tail = head - (.14 + .22 * math.sin(math.pi * p));
            canvas.drawRRect(
              RRect.fromRectAndRadius(
                Rect.fromLTRB(
                  tail * size.width,
                  0,
                  head * size.width,
                  size.height,
                ),
                radius,
              ),
              brush,
            );
          }
        }
        canvas.restore();
      case SfProgressType.circular:
        final d = size.shortestSide;
        final stroke = math.min(
          config.strokeWidth ?? config.size.strokeWidth,
          d / 2,
        );
        final ring = Rect.fromCircle(center: center, radius: (d - stroke) / 2);
        final brush = Paint()
          ..color = track
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke;
        canvas.drawOval(ring, brush);
        final stretch = switch (config.circularAnimation) {
          SfCircularProgressAnimation.rotate => false,
          SfCircularProgressAnimation.stretch => true,
          _ => d > 20,
        };
        final sweep =
            value ??
            (stretch ? .12 + .55 * (1 - math.cos(2 * math.pi * t)) / 2 : .68);
        if (sweep > 0) {
          canvas.drawArc(
            ring,
            -math.pi / 2 + 2 * math.pi * t,
            2 * math.pi * sweep,
            false,
            brush..color = ink,
          );
        }
      case SfProgressType.dots:
        final dot = math.min(
          config.dotSize ?? config.size.dotSize,
          size.width / 3,
        );
        for (var i = 0; i < 3; i++) {
          final wave = reduced
              ? .5
              : math
                    .pow(math.max(0, math.sin(2 * math.pi * (t - i * .115))), 2)
                    .toDouble();
          canvas.drawCircle(
            Offset(
              dot / 2 + i * (size.width - dot) / 2,
              center.dy + dot * (.24 - .8 * wave),
            ),
            dot * (.39 + .11 * wave),
            Paint()..color = ink.withValues(alpha: .42 + .58 * wave),
          );
        }
    }
  }

  @override
  bool shouldRepaint(_ProgressPainter old) =>
      old.config != config ||
      old.ink != ink ||
      old.reduced != reduced ||
      old.direction != direction;
}
