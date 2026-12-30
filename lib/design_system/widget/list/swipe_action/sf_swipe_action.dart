part of '../sf_list.dart';

enum SfSwipeActionMode { trigger, reveal }

@immutable
class SfSwipeActionItem {
  const SfSwipeActionItem({
    required this.label,
    required this.icon,
    required this.onTriggered,
    this.tone = SfActionTone.primary,
    this.enabled = true,
  });

  final String label;
  final IconData icon;
  final FutureOr<void> Function() onTriggered;
  final SfActionTone tone;
  final bool enabled;
}

@immutable
class SfSwipeActionStyle {
  const SfSwipeActionStyle({this.actionWidth = AppListTokens.swipeButtonWidth})
    : assert(actionWidth >= AppSpacing.space48);

  final double actionWidth;
}

class SfSwipeAction extends StatefulWidget {
  const SfSwipeAction({
    super.key,
    required this.child,
    this.startActions = const [],
    this.endActions = const [],
    this.mode = SfSwipeActionMode.trigger,
    this.enabled = true,
    this.hapticFeedback = true,
    this.style = const SfSwipeActionStyle(),
  });

  final Widget child;

  /// Actions revealed from the logical leading and trailing edges.
  /// Trigger mode uses the first two enabled actions on each side.
  final List<SfSwipeActionItem> startActions, endActions;
  final SfSwipeActionMode mode;
  final bool enabled, hapticFeedback;
  final SfSwipeActionStyle style;

  @override
  State<SfSwipeAction> createState() => _SfSwipeActionState();
}

class _SfSwipeActionState extends State<SfSwipeAction>
    with SingleTickerProviderStateMixin {
  late final _position = AnimationController.unbounded(vsync: this);
  double? _drag;
  double _destination = 0;
  double _width = 0;
  bool _reduce = false;
  bool _running = false;
  bool get _revealMode => widget.mode == SfSwipeActionMode.reveal;
  SfSwipeActionItem? _armed, _last;
  double get _direction =>
      Directionality.of(context) == TextDirection.ltr ? 1 : -1;

  List<SfSwipeActionItem> _actions(double distance) {
    final actions = (distance < 0 ? widget.endActions : widget.startActions)
        .where((action) => action.enabled);
    return (_revealMode ? actions : actions.take(2)).toList();
  }

  double _limit(double distance) {
    final actions = _actions(distance);
    if (actions.isEmpty) return 0;
    return !_revealMode
        ? _width
        : math.min(_width, actions.length * widget.style.actionWidth);
  }

  SfSwipeActionItem? _target(double distance) {
    if (_width <= 0 || distance == 0) return null;
    final actions = _actions(distance);
    if (actions.isEmpty) return null;
    final fraction = distance.abs() / _width;
    if (actions.length == 1) {
      return fraction >= AppListTokens.singleSwipeThreshold
          ? actions.first
          : null;
    }
    if (fraction >= AppListTokens.secondarySwipeThreshold) return actions[1];
    return fraction >= AppListTokens.primarySwipeThreshold
        ? actions.first
        : null;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce && _drag == null) _position.value = _destination;
  }

  @override
  void didUpdateWidget(SfSwipeAction oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled ||
        oldWidget.mode != widget.mode ||
        (_position.value != 0 && _actions(_position.value).isEmpty)) {
      _drag = null;
      _armed = _last = null;
      _destination = 0;
      _position.value = 0;
    }
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  void _move(double destination, {double velocity = 0}) {
    _drag = null;
    _armed = null;
    _destination = destination;
    if (_reduce || _position.value == destination) {
      _position.value = destination;
    } else {
      final spring = SpringDescription.withDampingRatio(
        mass: 1,
        stiffness: math
            .pow(2 * math.pi / AppMotion.swipeResponse, 2)
            .toDouble(),
        ratio: .84,
      );
      _position.animateWith(
        SpringSimulation(
          spring,
          _position.value,
          destination,
          velocity.clamp(-1800.0, 1800.0),
          snapToEnd: true,
        ),
      );
    }
    setState(() {});
  }

  void _update(DragUpdateDetails details) {
    if (_drag == null) return;
    final next = _drag! + details.delta.dx * _direction;
    _drag = next;
    final limit = _limit(next);
    final distance = next.abs();
    final extra = math.max(0.0, distance - limit);
    final offset = limit == 0
        ? 0.0
        : distance <= limit
        ? distance
        : limit +
              AppListTokens.swipeOvershoot *
                  extra /
                  (AppListTokens.swipeOvershoot + extra);
    if (!_revealMode) {
      final target = _target(next);
      if (target != _armed && widget.hapticFeedback && target != null) {
        unawaited(HapticFeedback.selectionClick());
      }
      _armed = target;
    }
    _position.value = next.sign * offset;
  }

  void _finish(DragEndDetails details) {
    final distance = _drag;
    if (distance == null) return;
    final velocity = details.velocity.pixelsPerSecond.dx * _direction;
    if (_revealMode) {
      final limit = _limit(distance);
      final opened =
          limit > 0 &&
          (distance.abs() >= limit / 2 ||
              (distance.abs() >= AppSpacing.space16 &&
                  velocity * distance.sign > 350));
      if (opened && _destination == 0 && widget.hapticFeedback) {
        unawaited(HapticFeedback.selectionClick());
      }
      _move(opened ? limit * distance.sign : 0, velocity: velocity);
      return;
    }
    final action = _target(distance);
    _last = action ?? _actions(distance).firstOrNull;
    _move(0, velocity: velocity * distance.sign < 0 ? velocity : 0);
    if (action != null) unawaited(_perform(action));
  }

  void _cancel() {
    if (_drag == null) return;
    _last = _target(_drag!) ?? _actions(_drag!).firstOrNull;
    _move(_destination);
  }

  Future<void> _perform(SfSwipeActionItem action) async {
    if (_running || !widget.enabled || !action.enabled) return;
    setState(() => _running = true);
    try {
      await action.onTriggered();
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  (Color, Color) _colors(BuildContext context, SfSwipeActionItem action) {
    final colors = Theme.of(context).colorScheme;
    return switch (action.tone) {
      SfActionTone.primary => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      SfActionTone.neutral => (
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
      SfActionTone.danger => (colors.errorContainer, colors.onErrorContainer),
    };
  }

  Widget _reveal(
    BuildContext context,
    List<SfSwipeActionItem> actions,
    double offset,
  ) => Align(
    alignment: offset >= 0
        ? AlignmentDirectional.centerStart
        : AlignmentDirectional.centerEnd,
    child: SizedBox(
      width: _limit(offset),
      child: Row(
        textDirection: offset >= 0
            ? Directionality.of(context)
            : Directionality.of(context) == TextDirection.ltr
            ? TextDirection.rtl
            : TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final action in actions)
            Expanded(
              child: Builder(
                builder: (context) {
                  final (background, foreground) = _colors(context, action);
                  return Material(
                    color: background,
                    child: InkWell(
                      onTap: _running
                          ? null
                          : () {
                              _move(0);
                              unawaited(_perform(action));
                            },
                      child: Center(
                        child: _caption(
                          context,
                          action,
                          foreground,
                          vertical: true,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    ),
  );

  Widget _caption(
    BuildContext context,
    SfSwipeActionItem action,
    Color color, {
    bool vertical = false,
  }) {
    final icon = Icon(action.icon, size: AppSpacing.space20, color: color);
    final label = Text(
      action.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: context.appTextStyles.actionLabel.copyWith(color: color),
    );
    return vertical
        ? Column(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space2,
            children: [
              icon,
              Flexible(child: label),
            ],
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: AppSpacing.space8,
            children: [icon, label],
          );
  }

  Widget _background(
    BuildContext context,
    double offset,
    List<SfSwipeActionItem> actions,
  ) {
    if (actions.isEmpty) return const SizedBox.shrink();
    if (_revealMode) {
      return OverflowBox(
        minWidth: 0,
        maxWidth: _limit(offset),
        alignment: offset >= 0
            ? AlignmentDirectional.centerStart
            : AlignmentDirectional.centerEnd,
        child: _reveal(context, actions, offset),
      );
    }
    final action = _drag == null
        ? _last ?? actions.first
        : _target(_drag!) ?? actions.first;
    final (background, foreground) = _colors(context, action);
    return ExcludeSemantics(
      child: AnimatedContainer(
        duration: _reduce ? Duration.zero : AppMotion.durationFast,
        curve: AppMotion.curveDecelerate,
        color: background,
        child: OverflowBox(
          alignment: offset >= 0
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          minWidth: 0,
          maxWidth: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space20),
            child: AnimatedSwitcher(
              duration: _reduce ? Duration.zero : AppMotion.durationFast,
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween(begin: .92, end: 1.0).animate(animation),
                  child: child,
                ),
              ),
              child: KeyedSubtree(
                key: ValueKey(action.label),
                child: _caption(context, action, foreground),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final available = [..._actions(1), ..._actions(-1)];
    final interactive = widget.enabled && available.isNotEmpty && !_running;
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedWidth) return widget.child;
        final width = constraints.maxWidth;
        if (_width != width) {
          _width = width;
          if (_destination != 0) {
            final next = _limit(_destination) * _destination.sign;
            if (next != _destination) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted && _destination != 0 && _drag == null) {
                  _move(_limit(_destination) * _destination.sign);
                }
              });
            }
          }
        }
        return TapRegion(
          enabled: _destination != 0,
          onTapOutside: (_) => _move(0),
          child: Semantics(
            customSemanticsActions: interactive
                ? {
                    for (final action in available)
                      CustomSemanticsAction(label: action.label): () {
                        _move(0);
                        unawaited(_perform(action));
                      },
                  }
                : null,
            child: Listener(
              onPointerCancel: (_) => _cancel(),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                dragStartBehavior: DragStartBehavior.down,
                excludeFromSemantics: true,
                onHorizontalDragStart: interactive
                    ? (_) {
                        _position.stop();
                        _drag = _position.value;
                        _armed = _last = null;
                      }
                    : null,
                onHorizontalDragUpdate: interactive ? _update : null,
                onHorizontalDragEnd: interactive ? _finish : null,
                onHorizontalDragCancel: interactive ? _cancel : null,
                child: AnimatedBuilder(
                  animation: _position,
                  child: widget.child,
                  builder: (context, child) {
                    final raw = _position.value;
                    final offset = raw.clamp(-_width, _width);
                    final actions = widget.enabled
                        ? _actions(offset)
                        : const <SfSwipeActionItem>[];
                    final opened = _revealMode && _destination != 0;
                    return ClipRect(
                      child: Stack(
                        children: [
                          PositionedDirectional(
                            start: offset >= 0 ? 0 : null,
                            end: offset < 0 ? 0 : null,
                            top: 0,
                            bottom: 0,
                            width: offset.abs(),
                            child: ClipRect(
                              key: const ValueKey(
                                'app-swipe-action-background',
                              ),
                              child: IgnorePointer(
                                ignoring: !opened || offset == 0,
                                child: ExcludeFocus(
                                  excluding: !opened,
                                  child: ExcludeSemantics(
                                    excluding: !opened,
                                    child: _background(
                                      context,
                                      offset,
                                      actions,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Transform.translate(
                            offset: Offset(offset * _direction, 0),
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              excludeFromSemantics: true,
                              onTap: opened ? () => _move(0) : null,
                              child: IgnorePointer(
                                ignoring: opened,
                                child: child,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
