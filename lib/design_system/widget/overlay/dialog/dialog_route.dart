part of 'sf_dialog.dart';

/// 通过 [Navigator.pop] 回传结果。遮罩或系统返回关闭时返回 null。
Future<T?> showSfDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  SfDialogAlignment alignment = SfDialogAlignment.auto,
  bool barrierDismissible = true,
  bool backDismissible = true,
  bool useRootNavigator = true,
}) {
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  final bottom = alignment._atBottom(MediaQuery.sizeOf(context));
  final reduce = MediaQuery.disableAnimationsOf(context);
  final enter = bottom ? AppMotion.bottomEnter : AppMotion.dialogEnter;
  final exit = bottom ? AppMotion.bottomExit : AppMotion.durationFast;
  return navigator.push(
    _SfDialogRoute<T>(
      placement: alignment,
      barrierDismissible: barrierDismissible,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierColor: overlayScrim(context),
      transitionDuration: reduce ? Duration.zero : enter,
      reverseTransitionDuration: reduce ? Duration.zero : exit,
      pageBuilder: (context, animation, secondaryAnimation) => themes.wrap(
        SafeArea(
          child: PopScope<T>(
            canPop: backDismissible,
            child: Builder(builder: builder),
          ),
        ),
      ),
    ),
  );
}

class _SfDialogRoute<T> extends RawDialogRoute<T> {
  _SfDialogRoute({
    required this.placement,
    required this.reverseTransitionDuration,
    required super.transitionDuration,
    required super.barrierDismissible,
    required super.barrierLabel,
    required super.barrierColor,
    required super.pageBuilder,
  }) : super(
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
         transitionBuilder: (context, animation, secondaryAnimation, child) =>
             child,
       );

  final SfDialogAlignment placement;
  @override
  final Duration reverseTransitionDuration;

  // 在入场中途关闭时，从当时的位移、缩放和透明度继续退场。
  double? _exitFrom;

  @override
  bool didPop(T? result) {
    _exitFrom = animation!.value;
    if (super.didPop(result)) return true;
    _exitFrom = null;
    return false;
  }

  double _opacity(Duration enter, Duration exit) {
    final start = _exitFrom ?? animation!.value;
    final opacity =
        (start * transitionDuration.inMicroseconds / enter.inMicroseconds)
            .clamp(0.0, 1.0);
    if (_exitFrom == null) return Curves.easeOut.transform(opacity);
    final progress =
        ((start - animation!.value) *
                reverseTransitionDuration.inMicroseconds /
                exit.inMicroseconds)
            .clamp(0.0, 1.0);
    return Curves.easeOut.transform(opacity) *
        (1 - Curves.easeIn.transform(progress));
  }

  @override
  Widget buildModalBarrier() => AnimatedBuilder(
    animation: animation!,
    builder: (context, _) {
      final instant =
          transitionDuration == Duration.zero ||
          MediaQuery.disableAnimationsOf(context);
      final opacity = instant
          ? 1.0
          : _opacity(AppMotion.durationStandard, AppMotion.durationFast);
      return ModalBarrier(
        color: barrierColor!.withValues(alpha: barrierColor!.a * opacity),
        semanticsLabel: barrierLabel,
        dismissible: barrierDismissible,
        // 遮罩有自己的关闭策略，与系统返回的 PopScope 独立。
        onDismiss: () {
          if (isCurrent && barrierDismissible) navigator!.pop();
        },
      );
    },
  );

  Widget animateSurface(Widget surface, bool bottom, bool reduce) =>
      AnimatedBuilder(
        animation: animation!,
        child: surface,
        builder: (context, child) {
          final instant = reduce || transitionDuration == Duration.zero;
          final start = _exitFrom ?? animation!.value;
          final curve = bottom
              ? AppMotion.bottomSpring
              : AppMotion.dialogDecelerate;
          final remaining = instant ? 0.0 : 1 - curve.transform(start);
          final exit = instant || _exitFrom == null || start == 0
              ? 0.0
              : AppMotion.overlayExit.transform(1 - animation!.value / start);
          final dy =
              AppSpacing.space48 * remaining * (1 - exit) +
              AppSpacing.space28 * exit;
          final scale =
              1 -
              (bottom ? .025 : .06) * remaining * (1 - exit) -
              (bottom ? .02 : .03) * exit;
          return IgnorePointer(
            ignoring: _exitFrom != null,
            child: Transform.translate(
              offset: Offset(0, bottom ? dy : 0),
              child: Transform.scale(
                scale: scale,
                alignment: bottom ? Alignment.bottomCenter : Alignment.center,
                child: Opacity(
                  opacity: instant
                      ? 1
                      : _opacity(
                          AppMotion.durationFast,
                          reverseTransitionDuration,
                        ),
                  child: child,
                ),
              ),
            ),
          );
        },
      );
}
