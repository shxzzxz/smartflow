import 'dart:async';
import 'dart:collection';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../theme/app_text_styles.dart';
import '../../../token/motion.dart';
import '../../../token/spacing.dart';
import '../../action/button/sf_button.dart';
import '../../action/button/sf_button_style.dart';
import '../../action/icon_button/sf_icon_button.dart';
import '../../navigation/bottom_navigation_bar/app_bottom_navigation_layout_scope.dart';
import '../../overlay/overlay_surface.dart';
import '../../surface/surface_material/sf_surface_material.dart';
import '../feedback_transition.dart';
import '../sf_status_tone.dart';

enum SfSnackBarVariant { compact, expanded }

enum SfSnackBarPosition { top, center, bottom }

enum SfSnackBarBehavior { replace, queue }

@immutable
class SfSnackBarAction {
  const SfSnackBarAction({required this.label, required this.onPressed});
  final String label;
  final VoidCallback onPressed;
}

void showSfSnackBar({
  required BuildContext context,
  required String message,
  Widget? leading,
  SfSnackBarAction? action,
  SfSnackBarVariant variant = SfSnackBarVariant.compact,
  SfStatusTone tone = SfStatusTone.neutral,
  bool? showIcon,
  bool showCloseIcon = false,
  SfSurfaceFinish material = SfSurfaceFinish.auto,
  Duration duration = const Duration(seconds: 3),
  bool dismissible = true,
  Offset offset = Offset.zero,
  SfSnackBarPosition position = SfSnackBarPosition.bottom,
  SfSnackBarBehavior behavior = SfSnackBarBehavior.replace,
}) {
  SfSnackBar(
    message: message,
    leading: leading,
    action: action,
    variant: variant,
    tone: tone,
    showIcon: showIcon,
    showCloseIcon: showCloseIcon,
    material: material,
  ).show(
    context,
    duration: duration,
    dismissible: dismissible,
    position: position,
    offset: offset,
    behavior: behavior,
  );
}

class SfSnackBar extends StatelessWidget {
  const SfSnackBar({
    super.key,
    required String this.message,
    this.leading,
    this.action,
    this.variant = SfSnackBarVariant.compact,
    this.tone = SfStatusTone.neutral,
    this.showIcon,
    this.showCloseIcon = false,
    this.material = SfSurfaceFinish.auto,
  }) : child = null;
  const SfSnackBar.custom({
    super.key,
    required Widget this.child,
    this.action,
    this.variant = SfSnackBarVariant.expanded,
    this.tone = SfStatusTone.neutral,
    this.showCloseIcon = false,
    this.material = SfSurfaceFinish.auto,
  }) : message = null,
       leading = null,
       showIcon = false;
  final String? message;
  final Widget? leading, child;
  final SfSnackBarAction? action;
  final SfSnackBarVariant variant;
  final SfStatusTone tone;
  final bool? showIcon;
  final bool showCloseIcon;
  final SfSurfaceFinish material;

  void show(
    BuildContext context, {
    Duration duration = const Duration(seconds: 3),
    bool dismissible = true,
    Offset offset = Offset.zero,
    SfSnackBarPosition position = SfSnackBarPosition.bottom,
    SfSnackBarBehavior behavior = SfSnackBarBehavior.replace,
  }) {
    final overlay = Navigator.of(context).overlay!;
    final channel = _channels[overlay] ??= _Channel(overlay);
    final bottom =
        context
            .getInheritedWidgetOfExactType<AppBottomNavigationLayoutScope>()
            ?.layout
            .floatingActionInset ??
        0;
    channel.add(
      _Notice(this, position, offset, bottom, duration, dismissible),
      behavior,
    );
  }

  static void dismiss(BuildContext context) =>
      _channels[Navigator.of(context).overlay!]?.dismiss();
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final accent = sfStatusToneColor(context, tone);
    final compact = variant == SfSnackBarVariant.compact;
    final action = this.action;
    final icon =
        leading ??
        ((showIcon ?? tone != SfStatusTone.neutral)
            ? Icon(statusIcon(tone))
            : null);
    final controls = <Widget>[
      if (action != null)
        SfButton(
          label: action.label,
          style: SfButtonDefaults.inline,
          onPressed: () {
            final host = context.findAncestorStateOfType<_HostState>();
            if (host?.exiting == true) return;
            host?.exit();
            action.onPressed();
          },
        ),
      if (showCloseIcon)
        SfIconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: '关闭',
          style: SfButtonDefaults.inline,
          onPressed: () => dismiss(context),
        ),
    ];
    return Semantics(
      liveRegion: true,
      child: OverlaySurface(
        material: material,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(compact ? 32 : 20),
        ),
        backgroundColor: Color.alphaBlend(
          accent.withValues(alpha: .065),
          colors.surfaceContainerLowest,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: AppSpacing.space16,
            vertical: controls.isEmpty ? AppSpacing.space12 : AppSpacing.space6,
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final stack =
                  controls.isNotEmpty &&
                  (box.maxWidth < 260 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20 ||
                      (action?.label.length ?? 0) > 5);
              final row = Row(
                mainAxisSize: compact ? MainAxisSize.min : MainAxisSize.max,
                spacing: AppSpacing.space8,
                children: [
                  if (icon != null)
                    IconTheme.merge(
                      data: IconThemeData(size: 20, color: accent),
                      child: icon,
                    ),
                  Flexible(
                    fit: compact ? FlexFit.loose : FlexFit.tight,
                    child:
                        child ??
                        Text(
                          message!,
                          style: context.appTextStyles.listTitle.copyWith(
                            color: colors.onSurface,
                          ),
                        ),
                  ),
                  if (!stack) ...controls,
                ],
              );
              if (!stack) return row;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  row,
                  Wrap(children: controls),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

final _channels = Expando<_Channel>();

class _Notice {
  const _Notice(
    this.bar,
    this.position,
    this.offset,
    this.bottom,
    this.duration,
    this.dismissible,
  );
  final SfSnackBar bar;
  final SfSnackBarPosition position;
  final Offset offset;
  final double bottom;
  final Duration duration;
  final bool dismissible;
  bool matches(_Notice other) =>
      bar.message != null &&
      bar.message == other.bar.message &&
      bar.tone == other.bar.tone &&
      bar.action?.label == other.bar.action?.label &&
      position == other.position &&
      bar.variant == other.bar.variant;
}

/// One entry per navigator, including requests received before the first frame.
class _Channel {
  _Channel(this.overlay);
  final OverlayState overlay;
  final pending = Queue<_Notice>();
  _Notice? replacement;
  final host = GlobalKey<_HostState>();
  OverlayEntry? entry;
  late _Notice current;
  void add(_Notice next, SfSnackBarBehavior behavior) {
    if (entry == null) {
      current = next;
      entry = OverlayEntry(
        maintainState: true,
        builder: (_) => _Host(key: host, channel: this),
      );
      overlay.insert(entry!);
      return;
    }
    final duplicate = current.matches(next);
    if (behavior == SfSnackBarBehavior.queue ||
        (!duplicate && current.bar.action != null)) {
      pending.addLast(next);
      return;
    }
    if (host.currentState?.exiting == true ||
        current.position != next.position) {
      replacement = next;
      dismiss();
      return;
    }
    current = next;
    host.currentState?.replace(duplicate);
  }

  void dismiss() {
    if (host.currentState case final state?) {
      state.exit();
    } else if (replacement != null || pending.isNotEmpty) {
      advance();
    } else {
      clear();
    }
  }

  void advance() {
    current = replacement ?? pending.removeFirst();
    replacement = null;
  }

  void clear() {
    entry?.remove();
    entry?.dispose();
    entry = null;
    _channels[overlay] = null;
  }
}

class _Host extends StatefulWidget {
  const _Host({required super.key, required this.channel});
  final _Channel channel;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> with SingleTickerProviderStateMixin {
  _Channel get channel => widget.channel;
  _Notice get notice => channel.current;
  late final _transition = AnimationController(
    vsync: this,
    duration: AppMotion.bottomEnter,
    reverseDuration: AppMotion.bottomExit,
  );
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool exiting = false, _held = false, _reduce = false, _started = false;
  int _version = 0;
  int _presentation = 0;
  double _drag = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      _started = true;
      _enter();
    } else if (_reduce && _transition.isAnimating) {
      _transition.value = exiting ? 0 : 1;
      if (exiting) {
        scheduleMicrotask(_advance);
      } else {
        _reset();
      }
    }
  }

  void _enter() {
    exiting = false;
    _drag = 0;
    _held = false;
    if (_reduce) {
      _transition.value = 1;
      _reset();
    } else {
      _transition.forward(from: 0).then((_) => _reset());
    }
  }

  void replace(bool duplicate) {
    setState(() {
      if (!duplicate) _version++;
    });
    _reset();
  }

  void _reset() {
    _timer?.cancel();
    _remaining = notice.duration;
    if (notice.bar.action != null && _remaining < const Duration(seconds: 6)) {
      _remaining = const Duration(seconds: 6);
    }
    _resume();
  }

  void _resume() {
    if (_held || exiting || !_transition.isCompleted) return;
    _timer?.cancel();
    _elapsed
      ..reset()
      ..start();
    _timer = Timer(_remaining, exit);
  }

  final _elapsed = Stopwatch();
  void _hold(bool held) {
    if (_held == held) return;
    setState(() => _held = held);
    if (held) {
      if (_timer?.isActive == true) {
        _elapsed.stop();
        _remaining -= _elapsed.elapsed;
        _timer?.cancel();
      }
    } else {
      _resume();
    }
  }

  void exit() {
    if (exiting || !mounted) return;
    exiting = true;
    _timer?.cancel();
    if (_reduce) {
      _advance();
    } else {
      _transition.reverse().then((_) => _advance());
    }
  }

  void _advance() {
    if (!mounted || !exiting) return;
    if (channel.pending.isEmpty && channel.replacement == null) {
      channel.clear();
      return;
    }
    setState(() {
      channel.advance();
      _presentation++;
      _enter();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _transition.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safe = media.viewPadding;
    final bottom = math.max(
      media.viewInsets.bottom,
      safe.bottom + notice.bottom,
    );
    final align = switch (notice.position) {
      SfSnackBarPosition.top => Alignment.topCenter,
      SfSnackBarPosition.bottom => Alignment.bottomCenter,
      SfSnackBarPosition.center => Alignment.center,
    };
    final content = Listener(
      onPointerDown: (_) => _hold(true),
      onPointerUp: (_) => _hold(false),
      onPointerCancel: (_) => _hold(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onVerticalDragUpdate: !notice.dismissible
            ? null
            : (details) => setState(() => _drag += details.primaryDelta!),
        onVerticalDragCancel: () => setState(() => _drag = 0),
        onVerticalDragEnd: !notice.dismissible
            ? null
            : (details) {
                if (_drag.abs() > 38 || details.primaryVelocity!.abs() > 480) {
                  exit();
                } else {
                  setState(() => _drag = 0);
                }
              },
        child: FeedbackTransition(
          key: ValueKey(_presentation),
          alignment: align,
          slide: .15,
          child: KeyedSubtree(key: ValueKey(_version), child: notice.bar),
        ),
      ),
    );
    return Positioned.fill(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          safe.left + 16,
          safe.top + 12,
          safe.right + 16,
          bottom + 12,
        ),
        child: Align(
          alignment: align,
          child: Transform.translate(
            offset: notice.offset,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AnimatedBuilder(
                animation: _transition,
                child: content,
                builder: (_, child) {
                  final t = _transition.value;
                  final eased = exiting
                      ? AppMotion.dialogDecelerate.transform(t)
                      : AppMotion.bottomSpring.transform(t);
                  return Opacity(
                    opacity: (t * 1.6).clamp(0, 1),
                    child: Transform.translate(
                      offset: Offset(0, align.y * 26 * (1 - eased) + _drag),
                      child: Transform.scale(
                        scale: 1 - (align.y == 0 ? .18 : .06) * (1 - eased),
                        child: child,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
