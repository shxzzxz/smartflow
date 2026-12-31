import 'package:flutter/material.dart';

import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/widget/surface/surface/sf_surface.dart';
import 'package:smartflow/design_system/widget/navigation/top_app_bar/sf_top_app_bar_appearance_scope.dart';

/// 顶部控件的共享外壳；经典样式保留交互层，玻璃样式提供悬浮表面。
class SfTopAppBarControlSurface extends StatelessWidget {
  const SfTopAppBarControlSurface({
    required this.child,
    super.key,
    this.borderRadius = AppRadius.radiusFull,
  });

  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final appearance = SfTopAppBarAppearanceScope.of(context);
    if (appearance.usesGlassHeader && !MediaQuery.highContrastOf(context)) {
      return SfSurface(
        style: SfHeaderGlassStyle.floating(
          appearance.headerControlGlass,
          radius: borderRadius,
        ),
        child: child,
      );
    }
    return Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(borderRadius),
      child: child,
    );
  }
}
