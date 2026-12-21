import 'package:flutter/widgets.dart';
import '../../token/motion.dart';

/// Only the incoming content determines the target size and accepts input.
class FeedbackTransition extends StatelessWidget {
  const FeedbackTransition({
    required this.child,
    this.enabled = true,
    this.slide = 0,
    this.alignment = Alignment.center,
    super.key,
  });
  final Widget? child;
  final bool enabled;
  final double slide;
  final AlignmentGeometry alignment;
  @override
  Widget build(BuildContext context) {
    if (!enabled || MediaQuery.disableAnimationsOf(context)) {
      return child ?? const SizedBox.shrink();
    }
    return AnimatedSize(
      duration: AppMotion.durationStandard,
      curve: AppMotion.dialogDecelerate,
      alignment: alignment,
      child: AnimatedSwitcher(
        duration: AppMotion.durationStandard,
        switchInCurve: AppMotion.curveDecelerate,
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: Offset(0, slide),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        layoutBuilder: (current, previous) => Stack(
          alignment: alignment,
          children: [
            for (final old in previous)
              Positioned.fill(
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: OverflowBox(
                      alignment: alignment,
                      minHeight: 0,
                      maxHeight: double.infinity,
                      minWidth: 0,
                      child: old,
                    ),
                  ),
                ),
              ),
            current ?? const SizedBox.shrink(),
          ],
        ),
        child: child,
      ),
    );
  }
}
