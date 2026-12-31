import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kPrimaryButton, kTouchSlop;
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../../../token/motion.dart';

/// 按钮和分段指示器共用的弹簧。改变目标时沿用当前速度。
enum SfButtonSpring {
  press(.16, 1),
  release(.34, .78),
  cancel(.2, 1),
  follow(.15, .85),
  returnToRest(.42, .56);

  const SfButtonSpring(this._response, this._damping);
  final double _response;
  final double _damping;

  void move(AnimationController controller, double target, {double? velocity}) {
    final spring = SpringDescription.withDampingRatio(
      mass: 1,
      stiffness: math.pow(2 * math.pi / _response, 2).toDouble(),
      ratio: _damping,
    );
    controller.animateWith(
      SpringSimulation(
        spring,
        controller.value,
        target,
        velocity ?? controller.velocity,
        snapToEnd: true,
      ),
    );
  }
}

/// 只观察指针事件，点击、长按、焦点及手势竞争交由内部 Material 控件处理。
class SfPressSurface extends StatefulWidget {
  const SfPressSurface({
    super.key,
    required this.scaleEnabled,
    required this.followPointer,
    required this.enabled,
    required this.child,
    this.statesController,
    this.pressDepth,
    this.tilt = false,
  });
  final bool scaleEnabled;
  final bool followPointer;
  final bool enabled;
  final Widget child;
  final WidgetStatesController? statesController;
  final double? pressDepth;
  final bool tilt;

  @override
  State<SfPressSurface> createState() => _PressSurfaceState();
}

class _PressSurfaceState extends State<SfPressSurface>
    with TickerProviderStateMixin {
  late final _amount = AnimationController.unbounded(vsync: this);
  final _light = _LightPosition();
  AnimationController? _glow;
  _DragMotion? _drag;
  int? _pointer;
  Offset _origin = Offset.zero;
  Offset _tilt = Offset.zero;
  Size _size = Size.zero;
  bool _reduce = false;
  bool _statePressed = false;

  @override
  void initState() {
    super.initState();
    widget.statesController?.addListener(_syncState);
  }

  bool get _enabled => widget.enabled && !_reduce;

  void _syncState() {
    final pressed = widget.statesController!.value.contains(
      WidgetState.pressed,
    );
    if (_statePressed == pressed) return;
    _statePressed = pressed;
    if (_pointer != null || !_enabled || !widget.scaleEnabled) return;
    if (pressed) {
      SfButtonSpring.press.move(_amount, 1);
    } else if (_amount.value > 0) {
      SfButtonSpring.release.move(_amount, 0);
    }
  }

  @override
  void didUpdateWidget(SfPressSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.statesController != oldWidget.statesController) {
      oldWidget.statesController?.removeListener(_syncState);
      widget.statesController?.addListener(_syncState);
      _statePressed = false;
    }
    if (!_enabled ||
        oldWidget.scaleEnabled != widget.scaleEnabled ||
        oldWidget.followPointer != widget.followPointer) {
      _reset();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) _reset();
  }

  void _reset() {
    _pointer = null;
    _amount.value = 0;
    _glow?.value = 0;
    _drag?.reset();
  }

  void _begin(PointerDownEvent event) {
    if (!_enabled || _pointer != null || event.buttons != kPrimaryButton) {
      return;
    }
    _size = context.size!;
    _pointer = event.pointer;
    _origin = event.localPosition;
    if (widget.tilt) _updateTilt(_origin);
    if (_light.hasListenersForPaint) {
      _glow ??= AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 90),
      )..addListener(() => _light.value = (_light.value.$1, _glow!.value));
      _light.value = (event.position, _glow!.value);
      _glow!.forward();
    }
    if (widget.followPointer && _drag == null) {
      setState(() => _drag = _DragMotion(this));
    }
    if (widget.scaleEnabled) {
      SfButtonSpring.press.move(_amount, 1);
    }
  }

  void _move(PointerMoveEvent event) {
    if (_pointer != event.pointer) return;
    final delta = event.localPosition - _origin;
    if (!(Offset.zero & _size).contains(event.localPosition) ||
        delta.dy.abs() > kTouchSlop && delta.dy.abs() > delta.dx.abs()) {
      _end(cancelled: true);
      return;
    }
    if (_glow != null) _light.value = (event.position, _glow!.value);
    if (widget.tilt) _updateTilt(event.localPosition);
    if (widget.followPointer) {
      _drag!.follow(delta);
    }
  }

  void _updateTilt(Offset position) {
    if (_size.isEmpty) return;
    final next = Offset(
      position.dx / _size.width - .5,
      position.dy / _size.height - .5,
    );
    if (next != _tilt) setState(() => _tilt = next);
  }

  void _end({bool cancelled = false}) {
    _pointer = null;
    final spring = cancelled ? SfButtonSpring.cancel : SfButtonSpring.release;
    // 快点可能在同一帧内结束，给下沉保留起始速度，不延后点击回调。
    if (widget.scaleEnabled) {
      final velocity = cancelled
          ? 0.0
          : _amount.value < .25
          ? math.max(10.0, _amount.velocity)
          : _amount.velocity;
      spring.move(_amount, 0, velocity: velocity);
    }
    _drag?.release(
      cancelled ? SfButtonSpring.cancel : SfButtonSpring.returnToRest,
    );
    final glow = _glow;
    if (glow != null) {
      if (!cancelled && glow.value < .62) glow.value = .62;
      glow.animateBack(
        0,
        duration: cancelled
            ? AppMotion.durationFast
            : AppMotion.durationStandard,
        curve: Curves.easeOut,
      );
    }
  }

  @override
  void dispose() {
    widget.statesController?.removeListener(_syncState);
    _amount.dispose();
    _drag?.dispose();
    _glow?.dispose();
    _light.dispose();
    super.dispose();
  }

  double _depth() {
    if (!widget.scaleEnabled) return 0;
    if (widget.pressDepth case final depth?) return depth;
    final side = math.max(32.0, _size.shortestSide);
    final length = math.max(side, _size.longestSide);
    // 短边、面积与长宽比共同控制体感，通栏按钮保留可见反馈。
    final amount =
        .094 * math.sqrt(40 / side) / (1 + .56 * (length / side - 1));
    return (amount * (widget.followPointer ? 1.28 : 1)).clamp(.012, .115);
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: _begin,
    onPointerMove: _move,
    onPointerUp: (event) {
      if (_pointer == event.pointer) _end();
    },
    onPointerCancel: (event) {
      if (_pointer == event.pointer) _end(cancelled: true);
    },
    child: AnimatedBuilder(
      animation: _drag == null
          ? _amount
          : Listenable.merge([_amount, ..._drag!.axes]),
      child: _LightScope(light: _light, child: widget.child),
      builder: (context, child) {
        final scale = 1 - _amount.value.clamp(-.35, 1.1) * _depth();
        if (widget.tilt) {
          final angle = _amount.value * .12;
          return Transform(
            alignment: Alignment.center,
            transformHitTests: false,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .001)
              ..rotateX(-_tilt.dy * angle)
              ..rotateY(_tilt.dx * angle)
              ..scaleByDouble(scale, scale, 1, 1),
            child: child,
          );
        }
        final stretch = 1 + (_drag?.stretch.value ?? 0).clamp(-.09, .09);
        return Transform.translate(
          offset: _drag?.offset ?? Offset.zero,
          transformHitTests: false,
          child: Transform.scale(
            scaleX: scale * stretch,
            scaleY: scale / stretch,
            transformHitTests: false,
            child: child,
          ),
        );
      },
    ),
  );
}

class _DragMotion {
  _DragMotion(TickerProvider vsync)
    : x = AnimationController.unbounded(vsync: vsync),
      y = AnimationController.unbounded(vsync: vsync),
      stretch = AnimationController.unbounded(vsync: vsync);
  final AnimationController x, y, stretch;
  List<AnimationController> get axes => [x, y, stretch];
  Offset get offset => Offset(x.value, y.value);

  void follow(Offset delta) {
    const distance = 9.0;
    const spring = SfButtonSpring.follow;
    final shift = delta * (distance / (24 + delta.distance));
    spring.move(x, shift.dx);
    spring.move(y, shift.dy);
    spring.move(stretch, (shift.dx.abs() - shift.dy.abs()) * .009);
  }

  void release(SfButtonSpring spring) {
    for (final axis in axes) {
      spring.move(axis, 0);
    }
  }

  void reset() {
    for (final axis in axes) {
      axis.value = 0;
    }
  }

  void dispose() {
    for (final axis in axes) {
      axis.dispose();
    }
  }
}

class _LightScope extends InheritedWidget {
  const _LightScope({required this.light, required super.child});
  final ValueNotifier<(Offset, double)> light;
  @override
  bool updateShouldNotify(_LightScope oldWidget) => light != oldWidget.light;
}

/// 在 Material 内绘制，避开额外的透明触控区域，且不覆盖文字。
class SfPressLight extends StatelessWidget {
  const SfPressLight({required this.child, super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final light = context
        .dependOnInheritedWidgetOfExactType<_LightScope>()!
        .light;
    return CustomPaint(painter: _Spotlight(light, context), child: child);
  }
}

class _Spotlight extends CustomPainter {
  _Spotlight(this.light, this.context) : super(repaint: light);
  final ValueNotifier<(Offset, double)> light;
  final BuildContext context;
  @override
  void paint(Canvas canvas, Size size) {
    final (position, opacity) = light.value;
    if (opacity == 0 || size.isEmpty) return;
    final center = (context.findRenderObject()! as RenderBox).globalToLocal(
      position,
    );
    final radius = math.min(size.height * 1.75, size.width * .75);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: .32 * opacity),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(_Spotlight oldDelegate) => oldDelegate.light != light;
}

class _LightPosition extends ValueNotifier<(Offset, double)> {
  _LightPosition() : super((Offset.zero, 0));
  bool get hasListenersForPaint => hasListeners;
}
