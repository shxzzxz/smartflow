import 'package:flutter/material.dart';

import '../../../theme/sf_button_theme.dart';
import '../../../token/spacing.dart';
import '../../../token/typography.dart';
import 'button_face.dart';
import 'sf_button_style.dart';

class SfButton extends StatelessWidget {
  const SfButton({
    super.key,
    required String this.label,
    this.description,
    required this.onPressed,
    this.leading,
    this.trailing,
    this.style,
    this.pressScaleEnabled,
    this.loading = false,
    this.loadingIndicator,
    this.onLongPress,
    this.statesController,
  }) : child = null;

  const SfButton.custom({
    super.key,
    required Widget this.child,
    required this.onPressed,
    this.style,
    this.pressScaleEnabled,
    this.loading = false,
    this.loadingIndicator,
    this.onLongPress,
    this.statesController,
  }) : label = null,
       description = null,
       leading = null,
       trailing = null;

  final String? label, description;
  final Widget? leading, trailing, child, loadingIndicator;
  final SfButtonStyle? style;

  /// 紧凑行内操作默认只变色，其余按钮默认同时缩放。
  final bool? pressScaleEnabled;
  final bool loading;
  final VoidCallback? onPressed, onLongPress;
  final WidgetStatesController? statesController;

  @override
  Widget build(BuildContext context) {
    final face = SfButtonFace(
      context,
      SfButtonFamily.button,
      style,
      pressScaleEnabled,
      loading,
      described: description != null,
    );
    final vertical = face.style.contentDirection == Axis.vertical;
    Widget labelWidget =
        child ??
        Text(
          label!,
          textAlign: TextAlign.center,
          maxLines: face.style.maxLines,
          overflow: face.style.overflow,
        );
    if (description != null) {
      labelWidget = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpacing.space2,
        children: [
          labelWidget,
          Opacity(
            opacity: .82,
            child: Text(
              description!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: AppTypography.fontSizeXs,
                height: AppTypography.lineHeightTitle,
                fontWeight: AppTypography.bodyWeight,
              ),
            ),
          ),
        ],
      );
    }
    final prefix = loading ? loadingIndicator ?? face.progress() : leading;
    final content = Flex(
      direction: vertical ? Axis.vertical : Axis.horizontal,
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedSwitcher(
          key: ValueKey(face.reduceMotion),
          duration: face.loadingDuration,
          child: prefix == null
              ? null
              : Padding(
                  key: ValueKey(loading),
                  padding: vertical
                      ? EdgeInsets.only(bottom: face.spacing)
                      : EdgeInsetsDirectional.only(end: face.spacing),
                  child: prefix,
                ),
        ),
        Flexible(
          child: vertical
              ? FittedBox(fit: BoxFit.scaleDown, child: labelWidget)
              : labelWidget,
        ),
        if (trailing != null) ...[
          SizedBox(width: face.spacing, height: face.spacing),
          trailing!,
        ],
      ],
    );
    return face.build(
      Semantics(liveRegion: loading, child: content),
      onPressed,
      onLongPress,
      statesController: statesController,
    );
  }
}
