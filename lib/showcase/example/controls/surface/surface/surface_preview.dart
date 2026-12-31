import 'package:flutter/material.dart';
import 'package:smartflow/design_system/design_system.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/showcase/framework/showcase_preview.dart';
import 'package:smartflow/showcase/framework/showcase_stage.dart';

import 'surface_playground.dart';

class SurfacePreview extends StatelessWidget {
  const SurfacePreview({super.key});

  @override
  Widget build(BuildContext context) {
    Widget sample(SfSurfaceFinish finish, {SfPressFeedback? feedback}) {
      final label = feedback == null
          ? surfaceFinishes[finish]!
          : surfaceFeedback[feedback]!;
      return SfSurface(
        style: SfSurfaceStyle(
          material: finish,
          radius: AppRadius.radiusXl,
          shadow: SfSurfaceShadow.low,
        ),
        onTap: feedback == null
            ? null
            : () => showcaseMessage(context, '按压反馈 · $label'),
        pressFeedback: feedback ?? SfPressFeedback.tint,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space16),
          child: Center(child: Text(label)),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.space24,
      children: [
        showcaseGroup('表面材质', [
          showcasePair(
            sample(SfSurfaceFinish.flat),
            sample(SfSurfaceFinish.soft),
          ),
          sample(SfSurfaceFinish.translucent),
          showcasePair(
            sample(SfSurfaceFinish.frosted),
            sample(SfSurfaceFinish.glass),
          ),
        ], background: ShowcaseBackground.landscape),
        showcaseGroup('按压反馈', [
          for (final feedback in SfPressFeedback.values)
            sample(SfSurfaceFinish.soft, feedback: feedback),
        ], background: ShowcaseBackground.dots),
      ],
    );
  }
}
