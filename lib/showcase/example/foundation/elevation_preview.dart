import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/elevation.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/design_system.dart';

class ElevationPreview extends StatelessWidget {
  const ElevationPreview({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.space16,
    children: [
      const SfCard(padding: EdgeInsets.zero, child: Text('普通表面阴影')),
      Text(
        '模糊 ${AppElevation.surfaceShadowBlur}，'
        '偏移 ${AppElevation.surfaceShadowOffset}，'
        '透明度 ${AppElevation.surfaceShadowOpacity}',
      ),
    ],
  );
}
