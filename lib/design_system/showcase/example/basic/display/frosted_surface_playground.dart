import 'package:flutter/material.dart';

import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_preview.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_frosted_surface.dart';

class FrostedSurfacePlayground extends StatefulWidget {
  const FrostedSurfacePlayground({super.key});

  @override
  State<FrostedSurfacePlayground> createState() =>
      _FrostedSurfacePlaygroundState();
}

class _FrostedSurfacePlaygroundState extends State<FrostedSurfacePlayground> {
  var _variant = AppFrostedSurfaceVariant.floating;
  var _radius = AppRadius.radiusXl;

  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _variant = AppFrostedSurfaceVariant.floating;
      _radius = AppRadius.radiusXl;
    }),
    preview: PreviewBackdrop(
      child: AppFrostedSurface(
        key: const ValueKey('playground-frosted'),
        variant: _variant,
        borderRadius: _radius,
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.space16),
          child: Text('玻璃材质跟随主题与已有外观参数'),
        ),
      ),
    ),
    controls: [
      ShowcaseChoice<AppFrostedSurfaceVariant>(
        label: '用途',
        property: 'variant',
        value: _variant,
        options: const {
          AppFrostedSurfaceVariant.floating: '悬浮玻璃',
          AppFrostedSurfaceVariant.background: '背景玻璃',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseSlider(
        label: '圆角',
        property: 'borderRadius',
        value: _radius,
        max: AppSpacing.space48,
        onChanged: (value) => setState(() => _radius = value),
      ),
    ],
  );
}
