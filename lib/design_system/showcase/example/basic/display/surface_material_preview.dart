import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/elevation.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_frosted_surface.dart';
import 'package:smartflow/design_system/widget/display/app_section_card.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';

class SurfaceMaterialPreview extends StatelessWidget {
  const SurfaceMaterialPreview({required this.kind, super.key});

  final String kind;

  @override
  Widget build(BuildContext context) => switch (kind) {
    'sectionCard' => const AppSectionCard(
      title: '分组标题',
      subtitle: '辅助说明',
      child: Text('内容由使用方组合'),
    ),
    'elevation' => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space16,
      children: [
        const AppSurface(child: Text('普通表面阴影')),
        Text(
          '模糊 ${AppElevation.surfaceShadowBlur}，'
          '偏移 ${AppElevation.surfaceShadowOffset}，'
          '透明度 ${AppElevation.surfaceShadowOpacity}',
        ),
      ],
    ),
    _ => const AppFrostedSurface(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.space16),
        child: Text('悬浮玻璃表面'),
      ),
    ),
  };
}
