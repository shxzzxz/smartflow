import 'package:flutter/widgets.dart';
import 'package:smartflow/design_system/token/motion.dart';

/// 从当前显示值过渡到最新目标。切换到即时反馈时保留子树和正在处理的手势。
class AppMotionBuilder<T extends Object> extends ImplicitlyAnimatedWidget {
  const AppMotionBuilder({
    required this.tween,
    required this.builder,
    required super.duration,
    super.curve = AppMotion.curveDecelerate,
    this.child,
    super.key,
  });

  final Tween<T> tween;
  final ValueWidgetBuilder<T> builder;
  final Widget? child;

  @override
  AnimatedWidgetBaseState<AppMotionBuilder<T>> createState() =>
      _AppMotionBuilderState<T>();
}

class _AppMotionBuilderState<T extends Object>
    extends AnimatedWidgetBaseState<AppMotionBuilder<T>> {
  Tween<T>? _tween;

  @override
  void forEachTween(TweenVisitor<dynamic> visitor) {
    _tween =
        visitor(
              _tween,
              widget.tween.end!,
              (value) => widget.tween..begin = value as T,
            )
            as Tween<T>;
  }

  @override
  void didUpdateWidget(AppMotionBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 目标未变时，Flutter 只更新 duration，正在运行的过渡仍按原时长播放。
    if (widget.duration == Duration.zero && controller.isAnimating) {
      controller.value = 1;
    }
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _tween!.evaluate(animation), widget.child);
}
