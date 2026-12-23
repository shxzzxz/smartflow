import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/motion.dart';
import 'package:smartflow/design_system/util/app_motion_builder.dart';
import 'package:smartflow/design_system/widget/surface/surface_material/sf_surface_material.dart';

/// 网格项使用一个可操作的语义节点，图标和截断文字由完整标签代替。
class ChoiceSurface extends StatelessWidget {
  const ChoiceSurface({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.background,
    required this.shape,
    required this.child,
    this.selectedShape,
    this.inkKey,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Color background;
  final ShapeBorder shape;
  final ShapeBorder? selectedShape;
  final Key? inkKey;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final highlight = Theme.of(context).colorScheme.primaryContainer;
    final finish = SfSurfaceFinish.soft.resolve(
      context,
      automatic: SfSurfaceFinish.soft,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: AppMotionBuilder<double>(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.durationStandard,
        tween: Tween(end: selected ? 1.0 : 0.0),
        builder: (_, progress, child) {
          final border = ShapeBorder.lerp(
            shape,
            selectedShape ?? shape,
            progress,
          )!;
          final color = Color.lerp(background, highlight, progress)!;
          final hasFinish =
              progress > 0 && finish.lit && border is OutlinedBorder;
          return Stack(
            fit: StackFit.passthrough,
            children: [
              if (hasFinish)
                Positioned.fill(
                  child: IgnorePointer(
                    child: SfSurfaceLayer(
                      material: finish,
                      backdrop: false,
                      shape: border,
                      color: color,
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              Material(
                animationDuration: Duration.zero,
                color: hasFinish ? Colors.transparent : color,
                shape: border,
                clipBehavior: Clip.antiAlias,
                child: child,
              ),
            ],
          );
        },
        child: InkWell(key: inkKey, onTap: onTap, child: child),
      ),
    );
  }
}
