import 'package:flutter/material.dart';
import '../../token/motion.dart';
import '../../util/app_disabled_opacity.dart';
import '../../util/app_motion_builder.dart';
import '../action/press_feedback/sf_press_feedback.dart';
import '../surface/surface_material/sf_surface_material.dart';
import 'selection_style.dart';

enum IndicatorKind { circle, square, dot, checkmark }

class SelectionIndicator extends StatelessWidget {
  const SelectionIndicator({
    super.key,
    required this.kind,
    required this.size,
    required this.colors,
    required this.material,
    required this.value,
    required this.onTap,
    required this.semanticLabel,
    required this.focusNode,
    required this.autofocus,
  });
  final IndicatorKind kind;
  final SfSelectionSize size;
  final SfSelectionColors colors;
  final SfSurfaceFinish material;
  final bool? value;
  final VoidCallback? onTap;
  final String? semanticLabel;
  final FocusNode? focusNode;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final primary = colors.active ?? scheme.primary;
    final diameter = size.diameter;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.durationStandard;
    final finish = material.resolve(context, automatic: SfSurfaceFinish.soft);
    final shape = kind == IndicatorKind.square
        ? RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(diameter * .28),
          )
        : const CircleBorder();
    final radio = kind == IndicatorKind.dot || kind == IndicatorKind.checkmark;
    final indicator = AppMotionBuilder<double>(
      tween: Tween(end: value == false ? 0.0 : 1.0),
      duration: duration,
      builder: (context, progress, _) {
        if (kind == IndicatorKind.checkmark) {
          return CustomPaint(
            painter: SelectionMark(colors.mark ?? primary, progress),
          );
        }
        final border = Color.lerp(
          colors.inactive ?? scheme.outline,
          primary,
          progress,
        )!;
        final dot = kind == IndicatorKind.dot;
        return DecoratedBox(
          decoration: ShapeDecoration(
            shape: shape.copyWith(
              side: BorderSide(
                color: border,
                width: MediaQuery.highContrastOf(context) ? 2.2 : 1.7,
              ),
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (progress > 0)
                Transform.scale(
                  scale: dot
                      ? Curves.easeOutBack.transform(progress) * .52
                      : progress,
                  child: SfSurfaceLayer(
                    material: finish,
                    backdrop: true,
                    shape: shape,
                    color: primary,
                    child: const SizedBox.expand(),
                  ),
                ),
              if (!dot)
                AppMotionBuilder<double>(
                  duration: duration,
                  tween: Tween(end: value == null ? 1.0 : 0.0),
                  builder: (_, mixed, _) => CustomPaint(
                    painter: SelectionMark(
                      colors.mark ?? scheme.onPrimary,
                      ((progress - .35) / .65).clamp(0, 1),
                      mixed: mixed,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    final target = Semantics(
      label: semanticLabel,
      checked: value ?? false,
      mixed: value == null,
      enabled: onTap != null,
      inMutuallyExclusiveGroup: radio,
      child: SfPressSurface(
        scaleEnabled: true,
        followPointer: false,
        enabled: onTap != null,
        child: Material(
          type: MaterialType.transparency,
          child: InkResponse(
            focusNode: focusNode,
            autofocus: autofocus,
            onTap: onTap,
            enableFeedback: false,
            radius: 21,
            child: SizedBox.square(
              dimension: kMinInteractiveDimension,
              child: Center(
                child: SizedBox.square(dimension: diameter, child: indicator),
              ),
            ),
          ),
        ),
      ),
    );
    return onTap == null ? AppDisabledOpacity.wrap(context, target) : target;
  }
}
