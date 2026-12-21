import '../../feedback/progress_indicator/sf_progress_indicator.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../util/app_disabled_opacity.dart';
import '../../action/press_feedback/sf_press_feedback.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../selection_style.dart';

enum SfSwitchSize {
  small(40, 24),
  medium(48, 28);

  const SfSwitchSize(this.width, this.height);
  final double width, height;
}

@immutable
class SfSwitchStyle {
  const SfSwitchStyle({
    this.size = SfSwitchSize.medium,
    this.material = SfSurfaceFinish.soft,
    this.colors = const SfSelectionColors(),
  });
  final SfSwitchSize size;
  final SfSurfaceFinish material;
  final SfSelectionColors colors;
}

class SfSwitch extends StatefulWidget {
  const SfSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.loading = false,
    this.thumbIcon,
    this.style = const SfSwitchStyle(),
    this.dragEnabled = true,
    this.hapticFeedback = true,
    this.focusNode,
    this.autofocus = false,
    this.semanticLabel,
    this.statesController,
  });
  final bool value, loading, dragEnabled, hapticFeedback, autofocus;
  final ValueChanged<bool>? onChanged;
  final Widget? thumbIcon;
  final SfSwitchStyle style;
  final FocusNode? focusNode;
  final String? semanticLabel;
  final WidgetStatesController? statesController;

  bool get _enabled => !loading && onChanged != null;
  void _commit(bool next) {
    if (!_enabled || next == value) return;
    if (hapticFeedback) HapticFeedback.selectionClick();
    onChanged!(next);
  }

  @override
  State<SfSwitch> createState() => _SfSwitchState();
}

class _SfSwitchState extends State<SfSwitch> with TickerProviderStateMixin {
  double get _target => widget.value ? 1 : 0;
  double get _travel => widget.style.size.width - widget.style.size.height;
  double get _direction =>
      Directionality.of(context) == TextDirection.ltr ? 1 : -1;
  late final _position = AnimationController.unbounded(
    vsync: this,
    value: _target,
  );
  late final _press = AnimationController.unbounded(vsync: this);
  double? _drag;
  bool _reduce = false;

  @override
  void initState() {
    super.initState();
    widget.statesController?.addListener(_rowChanged);
  }

  void _rowChanged() =>
      _highlight(widget.statesController!.value.contains(WidgetState.pressed));
  void _highlight(bool active) {
    if (!mounted || _reduce || _drag != null) return;
    if (active && widget._enabled) {
      SfButtonSpring.press.move(_press, 1);
    } else {
      SfButtonSpring.release.move(_press, 0);
    }
  }

  void _settle() {
    _drag = null;
    if (_reduce) {
      _position.value = _target;
      _press.value = 0;
    } else {
      SfButtonSpring.release.move(_position, _target);
      _highlight(false);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce && _drag == null) _settle();
  }

  @override
  void didUpdateWidget(SfSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.statesController != widget.statesController) {
      oldWidget.statesController?.removeListener(_rowChanged);
      widget.statesController?.addListener(_rowChanged);
    }
    if (oldWidget.value != widget.value ||
        oldWidget._enabled != widget._enabled ||
        oldWidget.dragEnabled != widget.dragEnabled) {
      _settle();
    }
  }

  void _update(DragUpdateDetails details) {
    if (_drag == null) return;
    final raw = _drag! + details.delta.dx * _direction / _travel;
    _drag = raw;
    final edge = raw.clamp(0.0, 1.0);
    final extra = raw - edge;
    _position.value = edge + .09 * extra / (.35 + extra.abs());
  }

  void _finish(DragEndDetails details) {
    if (_drag == null) return;
    final speed = details.velocity.pixelsPerSecond.dx * _direction;
    final next = speed.abs() > 220 ? speed > 0 : _position.value >= .5;
    _settle();
    widget._commit(next);
  }

  @override
  void dispose() {
    widget.statesController?.removeListener(_rowChanged);
    _press.dispose();
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget._enabled;
    final drag = enabled && widget.dragEnabled;
    final size = widget.style.size;
    final control = Semantics(
      label: widget.semanticLabel,
      toggled: widget.value,
      enabled: enabled,
      value: widget.loading ? '加载中' : null,
      child: GestureDetector(
        dragStartBehavior: DragStartBehavior.down,
        excludeFromSemantics: true,
        onHorizontalDragStart: !drag
            ? null
            : (_) {
                _highlight(true);
                _position.stop();
                _drag = _position.value;
              },
        onHorizontalDragUpdate: drag ? _update : null,
        onHorizontalDragEnd: drag ? _finish : null,
        onHorizontalDragCancel: drag
            ? () {
                if (_drag != null) _settle();
              }
            : null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: enabled ? () => widget._commit(!widget.value) : null,
            onHighlightChanged: _highlight,
            focusNode: widget.focusNode,
            autofocus: widget.autofocus,
            customBorder: const StadiumBorder(),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            child: SizedBox.square(
              dimension: kMinInteractiveDimension,
              child: Center(
                child: SizedBox(
                  width: size.width,
                  height: size.height,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([_press, _position]),
                    builder: _track,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return enabled || widget.loading
        ? control
        : AppDisabledOpacity.wrap(context, control);
  }

  Widget _track(BuildContext context, Widget? child) {
    final style = widget.style;
    final scheme = Theme.of(context).colorScheme;
    final finish = style.material.resolve(
      context,
      automatic: SfSurfaceFinish.soft,
    );
    final progress = _position.value.clamp(0.0, 1.0);
    final active = style.colors.active ?? scheme.primary;
    final inactive =
        style.colors.inactive ??
        (MediaQuery.highContrastOf(context)
            ? scheme.outline
            : Color.alphaBlend(
                scheme.onSurface.withValues(alpha: .19),
                scheme.surface,
              ));
    final diameter = style.size.height - 6;
    final stretch = diameter * .2 * _press.value;
    final thumb = style.colors.thumb ?? Colors.white;
    final icon =
        style.colors.mark ??
        (thumb.computeLuminance() > .5
            ? (scheme.brightness == Brightness.light
                  ? active
                  : scheme.onPrimary)
            : Colors.white);
    return SfSurfaceLayer(
      material: finish,
      backdrop: true,
      shape: const StadiumBorder(),
      color: Color.lerp(inactive, active, progress)!,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 3 + _position.value * (_travel - stretch),
            top: 3,
            width: diameter + stretch,
            height: diameter,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: thumb,
                shadows: finish.lit
                    ? const [
                        BoxShadow(
                          color: Color(0x38000000),
                          offset: Offset(0, 1),
                          blurRadius: 3,
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: widget.loading
                    ? SizedBox.square(
                        dimension: diameter * .62,
                        child: SfProgressIndicator.circular(
                          color: icon,
                          strokeWidth: 2,
                        ),
                      )
                    : IconTheme(
                        data: IconThemeData(size: diameter * .7, color: icon),
                        child: widget.thumbIcon ?? const SizedBox.shrink(),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 将整行按压传给滑块。内部点击和横向拖动通过手势竞技场与整行互斥。
class SwitchRowInteraction extends StatefulWidget {
  const SwitchRowInteraction({
    super.key,
    required this.value,
    required this.onChanged,
    required this.builder,
  });
  final bool value;
  final ValueChanged<bool>? onChanged;
  final Widget Function(
    SfSwitch control,
    WidgetStatesController states,
    VoidCallback? onTap,
  )
  builder;
  @override
  State<SwitchRowInteraction> createState() => _SwitchRowInteractionState();
}

class _SwitchRowInteractionState extends State<SwitchRowInteraction> {
  final _states = WidgetStatesController();
  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final control = SfSwitch(
      value: widget.value,
      onChanged: widget.onChanged,
      statesController: _states,
    );
    return MergeSemantics(
      child: widget.builder(
        control,
        _states,
        control._enabled ? () => control._commit(!control.value) : null,
      ),
    );
  }
}
