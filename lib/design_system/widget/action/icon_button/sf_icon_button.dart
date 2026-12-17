import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as m show IconButton;

import '../../../theme/sf_button_theme.dart';
import '../button/button_face.dart';
import '../button/sf_button_style.dart';

class SfIconButton extends StatelessWidget {
  const SfIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.onLongPress,
    this.selected,
    this.selectedIcon,
    this.loading = false,
    this.style,
    this.pressScaleEnabled = true,
    this.statesController,
  });

  final Widget icon;
  final Widget? selectedIcon;
  final String tooltip;
  final VoidCallback? onPressed, onLongPress;
  final bool? selected;
  final bool loading;
  final SfButtonStyle? style;
  final bool pressScaleEnabled;
  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    final face = SfButtonFace(
      context,
      SfButtonFamily.icon,
      style,
      pressScaleEnabled,
      loading,
    );
    final current = selected == true ? selectedIcon ?? icon : icon;
    final content = AnimatedSwitcher(
      key: ValueKey(face.reduceMotion),
      duration: loading ? face.loadingDuration : face.duration,
      transitionBuilder: _iconTransition,
      child: KeyedSubtree(
        key: ValueKey((loading, selected)),
        child: loading ? face.progress() : current,
      ),
    );
    return face.wrap(
      m.IconButton(
        icon: Semantics(liveRegion: loading, child: content),
        tooltip: tooltip,
        isSelected: selected,
        style: face.materialStyle(),
        statesController: statesController,
        onPressed: loading ? null : onPressed,
        onLongPress: loading ? null : onLongPress,
      ),
      onPressed != null || onLongPress != null,
      statesController,
    );
  }

  static Widget _iconTransition(Widget child, Animation<double> animation) =>
      FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: .72, end: 1.0).animate(animation),
          child: child,
        ),
      );
}
