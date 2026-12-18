import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../token/motion.dart';
import '../../../util/app_disabled_opacity.dart';
import '../../../util/app_motion_builder.dart';
import '../../action/press_feedback/sf_press_feedback.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../selection_style.dart';

enum SfSliderVariant { filled, slim }

enum SfSliderHapticFeedback { auto, none, edge, step }

@immutable
class SfSliderStyle {
  const SfSliderStyle({
    this.variant = SfSliderVariant.filled,
    this.material = SfSurfaceFinish.soft,
    this.colors = const SfSelectionColors(),
  });
  final SfSliderVariant variant;
  final SfSurfaceFinish material;
  final SfSelectionColors colors;
}

class SfSlider extends StatefulWidget {
  const SfSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.onChangeStart,
    this.onChangeEnd,
    this.keyPoints = const [],
    this.snapThreshold = .02,
    this.showTicks = true,
    this.showValueIndicator = false,
    this.valueFormatter,
    this.style = const SfSliderStyle(),
    this.hapticFeedback = SfSliderHapticFeedback.auto,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
  }) : assert(min <= value && value <= max),
       assert(divisions == null || divisions > 0),
       assert(snapThreshold >= 0 && snapThreshold <= 1);
  final double value, min, max, snapThreshold;
  final int? divisions;
  final List<double> keyPoints;
  final ValueChanged<double>? onChanged, onChangeStart, onChangeEnd;
  final String Function(double)? valueFormatter;
  final bool showTicks, showValueIndicator, autofocus;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final SfSliderStyle style;
  final SfSliderHapticFeedback hapticFeedback;
  @override
  State<SfSlider> createState() => _SfSliderState();
}

class _SfSliderState extends State<SfSlider>
    with SingleTickerProviderStateMixin {
  static const _inset = 12.0;
  late final _press = AnimationController.unbounded(vsync: this);
  double? _last;
  bool _pointerDown = false;
  bool _snapGesture = false;
  double get _range => widget.max - widget.min;
  bool get _enabled => widget.onChanged != null && _range > 0;
  double _fraction(double value) =>
      _range == 0 ? 0 : (value - widget.min) / _range;
  double _step(double value) {
    final count = widget.divisions;
    if (count == null || _range == 0) return value;
    return widget.min + (_fraction(value) * count).round() / count * _range;
  }

  double _snap(double raw) {
    // 保留端点。方向键和读屏每次前进一档，避免在磁吸区内反复选中同一档。
    if (raw == widget.min || raw == widget.max || !_snapGesture) {
      return _step(raw);
    }
    var nearest = raw;
    var distance = widget.snapThreshold * _range;
    for (final point in widget.keyPoints) {
      final gap = (point - raw).abs();
      if (gap <= distance) {
        distance = gap;
        nearest = point;
      }
    }
    return _step(nearest);
  }

  String _format(double value) =>
      widget.valueFormatter?.call(value) ??
      (_range == 1 && widget.min == 0 && widget.divisions == null
          ? '${(value * 100).round()}%'
          : value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), ''));

  void _start(double value) {
    _last = value;
    _snapGesture = _pointerDown;
    if (!MediaQuery.disableAnimationsOf(context)) {
      SfButtonSpring.press.move(_press, 1);
    }
    widget.onChangeStart?.call(value);
  }

  void _change(double raw, bool dense) {
    final value = _snap(raw);
    if (value == (_last ?? widget.value)) return;
    if (_last != null) _last = value;
    final edge = value == widget.min || value == widget.max;
    final step = widget.divisions != null || widget.keyPoints.contains(value);
    final feedback = switch (widget.hapticFeedback) {
      SfSliderHapticFeedback.auto => edge || (!dense && step),
      SfSliderHapticFeedback.none => false,
      SfSliderHapticFeedback.edge => edge,
      SfSliderHapticFeedback.step => step || edge,
    };
    if (feedback) HapticFeedback.selectionClick();
    widget.onChanged?.call(value);
  }

  void _end(double value) {
    _last = null;
    if (!MediaQuery.disableAnimationsOf(context)) {
      SfButtonSpring.release.move(_press, 0);
    }
    widget.onChangeEnd?.call(_snap(value));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) _press.value = 0;
  }

  @override
  void didUpdateWidget(SfSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled) {
      _press.value = 0;
      _last = null;
    }
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    assert(
      widget.keyPoints.every(
        (point) =>
            point >= widget.min &&
            point <= widget.max &&
            (_step(point) - point).abs() <= _range * 1e-9,
      ),
      '关键点需在范围内并落在合法档位',
    );
    final value = _step(widget.value);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final theme = SliderTheme.of(context).copyWith(
      trackShape: const RectangularSliderTrackShape(),
      trackHeight: 0,
      thumbShape: SliderComponentShape.noThumb,
      tickMarkShape: SliderTickMarkShape.noTickMark,
      overlayShape: const RoundSliderOverlayShape(overlayRadius: _inset),
      showValueIndicator: widget.showValueIndicator
          ? ShowValueIndicator.onDrag
          : ShowValueIndicator.never,
    );
    final control = LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 240.0;
        final travel = math.max(0.0, width - 2 * _inset);
        final divisions = widget.divisions;
        final dense = (divisions ?? widget.keyPoints.length) * 12 > travel;
        final ticks = <double>{
          if (widget.showTicks && !dense) ...[
            if (divisions != null)
              for (var i = 1; i < divisions; i++) i / divisions,
            ...widget.keyPoints.map(_fraction),
          ],
        };
        return SizedBox(
          width: width,
          height: kMinInteractiveDimension,
          child: Listener(
            onPointerDown: (_) => _pointerDown = true,
            onPointerUp: (_) => _pointerDown = false,
            onPointerCancel: (_) => _pointerDown = false,
            child: Stack(
              fit: StackFit.expand,
              children: [
                AppMotionBuilder<double>(
                  tween: Tween(end: _fraction(value)),
                  duration: reduce || (divisions == null && _last != null)
                      ? Duration.zero
                      : AppMotion.durationFast,
                  builder: (context, progress, _) => AnimatedBuilder(
                    animation: _press,
                    builder: (context, _) =>
                        _track(context, travel, progress, ticks),
                  ),
                ),
                Semantics(
                  label: widget.semanticLabel,
                  child: SliderTheme(
                    data: theme,
                    child: Slider(
                      value: value,
                      min: widget.min,
                      max: widget.max,
                      divisions: divisions,
                      label: widget.showValueIndicator ? _format(value) : null,
                      semanticFormatterCallback: _format,
                      autofocus: widget.autofocus,
                      focusNode: widget.focusNode,
                      onChangeStart: _start,
                      onChangeEnd: _end,
                      onChanged: _enabled ? (raw) => _change(raw, dense) : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    return _enabled ? control : AppDisabledOpacity.wrap(context, control);
  }

  Widget _track(
    BuildContext context,
    double travel,
    double progress,
    Set<double> ticks,
  ) {
    final style = widget.style;
    final scheme = Theme.of(context).colorScheme;
    final finish = style.material.resolve(
      context,
      automatic: SfSurfaceFinish.soft,
    );
    final active = style.colors.active ?? scheme.primary;
    final inactive =
        style.colors.inactive ??
        Color.alphaBlend(
          scheme.onSurface.withValues(
            alpha: MediaQuery.highContrastOf(context) ? .3 : .115,
          ),
          scheme.surface,
        );
    final slim = style.variant == SfSliderVariant.slim;
    final press = _press.value;
    final height = slim ? 6 + 3 * press : 20 + 8 * press;
    final diameter = 20 + 4 * press;
    final center = _inset + progress * travel;
    final inset = slim ? _inset : 0.0;
    final fill = slim ? progress * travel : center + 8 + 4 * progress;
    final mark = style.colors.mark ?? scheme.onPrimary;
    final edge = 1 - math.min(1.0, math.min(progress, 1 - progress) * 20);
    return Stack(
      alignment: Alignment.center,
      children: [
        PositionedDirectional(
          start: inset,
          end: inset,
          height: height,
          child: SfSurfaceLayer(
            material: finish,
            backdrop: true,
            shape: const StadiumBorder(),
            color: inactive,
            child: Stack(
              children: [
                PositionedDirectional(
                  start: 0,
                  width: fill,
                  top: 0,
                  bottom: 0,
                  child: SfSurfaceLayer(
                    material: finish,
                    backdrop: false,
                    shape: const StadiumBorder(),
                    color: active,
                    child: const SizedBox.expand(),
                  ),
                ),
                for (final tick in ticks)
                  PositionedDirectional(
                    start: _inset - inset + tick * travel - 1.5,
                    top: (height - 3) / 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: (tick <= progress ? mark : scheme.onSurface)
                            .withValues(alpha: .48),
                      ),
                      child: const SizedBox.square(dimension: 3),
                    ),
                  ),
                if (finish.lit && press > 0)
                  PositionedDirectional(
                    start: center - inset - 42,
                    width: 84,
                    top: 0,
                    bottom: 0,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            Colors.white.withValues(alpha: .22 * press),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (slim)
          PositionedDirectional(
            start: center - diameter / 2,
            width: diameter,
            height: diameter,
            child: Transform.scale(
              scaleX: 1 - .09 * edge * press,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: style.colors.thumb ?? Colors.white,
                  border: Border.all(color: active, width: 2),
                  boxShadow: finish.lit
                      ? const [
                          BoxShadow(
                            color: Color(0x30000000),
                            blurRadius: 5,
                            offset: Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
              ),
            ),
          ),
        if (!slim)
          PositionedDirectional(
            start: center - 1.5,
            width: 3,
            height: height * (.52 - .08 * edge * press),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: style.colors.thumb ?? mark,
              ),
            ),
          ),
      ],
    );
  }
}
