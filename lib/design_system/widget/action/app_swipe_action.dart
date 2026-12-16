import 'dart:async';

import 'package:flutter/material.dart';

import 'package:smartflow/design_system/theme/app_text_styles.dart';
import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/app_motion_builder.dart';

enum AppSwipeActionTone { primary, danger }

class AppSwipeActionItem {
  const AppSwipeActionItem({
    required this.label,
    required this.icon,
    required this.onTriggered,
    this.tone = AppSwipeActionTone.primary,
  });

  final String label;
  final IconData icon;
  final FutureOr<void> Function() onTriggered;
  final AppSwipeActionTone tone;
}

class AppSwipeAction extends StatefulWidget {
  const AppSwipeAction({
    required this.dismissibleKey,
    required this.label,
    required this.icon,
    required this.onTriggered,
    required this.child,
    super.key,
    this.tone = AppSwipeActionTone.primary,
    this.secondaryAction,
  });

  final Key dismissibleKey;
  final String label;
  final IconData icon;
  final FutureOr<void> Function() onTriggered;
  final Widget child;
  final AppSwipeActionTone tone;
  final AppSwipeActionItem? secondaryAction;

  @override
  State<AppSwipeAction> createState() => _AppSwipeActionState();
}

class _AppSwipeActionState extends State<AppSwipeAction> {
  static const _singleActionThreshold = 0.4;
  static const _progressivePrimaryThreshold = 0.25;
  static const _secondaryThreshold = 0.55;

  double _dragExtent = 0;
  double _availableWidth = 1;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _availableWidth = constraints.maxWidth;
        final action = _activeAction;
        return ClipRect(
          key: widget.dismissibleKey,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: _dragExtent,
                child: SizedBox(
                  key: const ValueKey('app-swipe-action-background'),
                  child: _ActionBackground(
                    label: action.label,
                    icon: action.icon,
                    tone: action.tone,
                  ),
                ),
              ),
              Listener(
                // 已识别的水平拖动收到 PointerCancel 时也会走 dragEnd。
                onPointerCancel: (_) => _reset(),
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onHorizontalDragStart: (_) {
                    setState(() => _dragging = true);
                  },
                  onHorizontalDragUpdate: (details) {
                    setState(() {
                      _dragExtent = (_dragExtent + details.delta.dx).clamp(
                        0,
                        _availableWidth,
                      );
                    });
                  },
                  onHorizontalDragEnd: (_) => _finishDrag(),
                  onHorizontalDragCancel: _reset,
                  child: AppMotionBuilder<double>(
                    duration:
                        _dragging || MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : AppMotion.durationStandard,
                    tween: Tween(end: _dragExtent),
                    builder: (_, extent, child) => Transform.translate(
                      offset: Offset(extent, 0),
                      child: child,
                    ),
                    child: widget.child,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  AppSwipeActionItem get _primaryAction => AppSwipeActionItem(
    label: widget.label,
    icon: widget.icon,
    onTriggered: widget.onTriggered,
    tone: widget.tone,
  );

  AppSwipeActionItem get _activeAction {
    final secondary = widget.secondaryAction;
    if (secondary != null && _dragFraction >= _secondaryThreshold) {
      return secondary;
    }
    return _primaryAction;
  }

  double get _dragFraction => _dragExtent / _availableWidth;

  Future<void> _finishDrag() async {
    final fraction = _dragFraction;
    final action = switch (widget.secondaryAction) {
      final secondary? when fraction >= _secondaryThreshold => secondary,
      _ when fraction >= _primaryThreshold => _primaryAction,
      _ => null,
    };
    _reset();
    if (action != null) await action.onTriggered();
  }

  double get _primaryThreshold => widget.secondaryAction == null
      ? _singleActionThreshold
      : _progressivePrimaryThreshold;

  void _reset() {
    if (!mounted) return;
    setState(() {
      _dragging = false;
      _dragExtent = 0;
    });
  }
}

class _ActionBackground extends StatelessWidget {
  const _ActionBackground({
    required this.label,
    required this.icon,
    required this.tone,
  });

  final String label;
  final IconData icon;
  final AppSwipeActionTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final styles = context.appTextStyles;
    final (backgroundColor, foregroundColor) = switch (tone) {
      AppSwipeActionTone.primary => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      AppSwipeActionTone.danger => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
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
                Icon(icon, size: AppSpacing.space20, color: foregroundColor),
                const SizedBox(width: AppSpacing.space8),
                Text(
                  label,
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
