import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import '../../action/button/sf_button_style.dart' show SfActionTone;
import 'package:smartflow/design_system/util/app_motion_builder.dart';

class AppSwipeActionItem {
  const AppSwipeActionItem({
    required this.label,
    required this.icon,
    required this.onTriggered,
    this.tone = SfActionTone.primary,
  });

  final String label;
  final IconData icon;
  final FutureOr<void> Function() onTriggered;
  final SfActionTone tone;
}

class AppSwipeAction extends StatefulWidget {
  const AppSwipeAction({
    required this.primaryAction,
    required this.child,
    super.key,
    this.secondaryAction,
  });

  final Widget child;
  final AppSwipeActionItem primaryAction;
  final AppSwipeActionItem? secondaryAction;

  @override
  State<AppSwipeAction> createState() => _AppSwipeActionState();
}

class _AppSwipeActionState extends State<AppSwipeAction> {
  static const _singleActionThreshold = 0.4;
  static const _progressivePrimaryThreshold = 0.25;
  static const _secondaryThreshold = 0.55;

  double _dragExtent = 0;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // 回位时保留最后的操作，避免删除背景在松手时切回编辑。
        final action = _target(width) ?? widget.primaryAction;
        return Semantics(
          customSemanticsActions: {
            for (final item in [widget.primaryAction, ?widget.secondaryAction])
              CustomSemanticsAction(label: item.label): item.onTriggered,
          },
          child: Listener(
            // 已识别的水平拖动收到 PointerCancel 时也会走 dragEnd。
            onPointerCancel: (_) => _reset(),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onHorizontalDragStart: (_) => setState(() {
                _dragExtent = 0;
                _dragging = true;
              }),
              onHorizontalDragUpdate: (details) {
                if (!_dragging) return;
                setState(() {
                  _dragExtent = (_dragExtent + details.delta.dx).clamp(
                    0,
                    width,
                  );
                });
              },
              onHorizontalDragEnd: (_) => _finishDrag(width),
              onHorizontalDragCancel: _reset,
              child: AppMotionBuilder<double>(
                duration: _dragging || MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : AppMotion.durationStandard,
                tween: Tween(end: _dragging ? _dragExtent : 0.0),
                builder: (_, extent, child) => ClipRect(
                  child: Stack(
                    children: [
                      Positioned(
                        left: 0,
                        top: 0,
                        bottom: 0,
                        width: extent,
                        child: ExcludeSemantics(
                          key: const ValueKey('app-swipe-action-background'),
                          child: _ActionBackground(action: action),
                        ),
                      ),
                      Transform.translate(
                        offset: Offset(extent, 0),
                        child: child,
                      ),
                    ],
                  ),
                ),
                child: widget.child,
              ),
            ),
          ),
        );
      },
    );
  }

  AppSwipeActionItem? _target(double width) {
    if (width <= 0) return null;
    final fraction = _dragExtent / width;
    final secondary = widget.secondaryAction;
    if (secondary != null && fraction >= _secondaryThreshold) return secondary;
    final primaryThreshold = secondary == null
        ? _singleActionThreshold
        : _progressivePrimaryThreshold;
    return fraction >= primaryThreshold ? widget.primaryAction : null;
  }

  void _finishDrag(double width) {
    if (!_dragging) return;
    final action = _target(width);
    _reset();
    action?.onTriggered();
  }

  void _reset() {
    if (!mounted || !_dragging) return;
    setState(() => _dragging = false);
  }
}

class _ActionBackground extends StatelessWidget {
  const _ActionBackground({required this.action});

  final AppSwipeActionItem action;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    final (backgroundColor, foregroundColor) = switch (action.tone) {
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
    return DecoratedBox(
      decoration: BoxDecoration(color: backgroundColor),
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: 0,
          maxWidth: double.infinity,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  action.icon,
                  size: AppSpacing.space20,
                  color: foregroundColor,
                ),
                const SizedBox(width: AppSpacing.space8),
                Text(
                  action.label,
                  style: styles.actionLabel.copyWith(color: foregroundColor),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
