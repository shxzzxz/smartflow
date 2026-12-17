import 'package:flutter/material.dart';

import '../../../theme/sf_button_theme.dart';
import '../button/button_face.dart';
import '../button/sf_button_style.dart';

class SfFloatingActionButton extends StatelessWidget {
  const SfFloatingActionButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.label,
    this.onLongPress,
    this.visible = true,
    this.extended = true,
    this.style,
    this.pressScaleEnabled = true,
  }) : assert(tooltip != null || label != null);

  final Widget icon;
  final String? tooltip, label;
  final VoidCallback? onPressed, onLongPress;
  final bool visible, extended;
  final SfButtonStyle? style;
  final bool pressScaleEnabled;

  @override
  Widget build(BuildContext context) {
    final face = SfButtonFace(
      context,
      SfButtonFamily.floating,
      style,
      pressScaleEnabled,
      false,
    );
    final showLabel = label != null && extended;
    final content = AnimatedSize(
      duration: face.duration,
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.centerStart,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          if (showLabel) ...[
            SizedBox(width: face.spacing),
            Flexible(
              child: Text(label!, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ],
        ],
      ),
    );
    return ExcludeSemantics(
      excluding: !visible,
      child: IgnorePointer(
        ignoring: !visible,
        child: ExcludeFocus(
          excluding: !visible,
          child: AnimatedSwitcher(
            key: ValueKey(face.reduceMotion),
            duration: face.duration,
            transitionBuilder: _visibilityTransition,
            child: visible
                ? Tooltip(
                    message: tooltip ?? label!,
                    excludeFromSemantics: showLabel,
                    child: face.build(content, onPressed, onLongPress),
                  )
                : null,
          ),
        ),
      ),
    );
  }

  static Widget _visibilityTransition(
    Widget child,
    Animation<double> animation,
  ) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: animation.drive(CurveTween(curve: Curves.easeOutBack)),
      child: child,
    ),
  );
}
