import 'package:smartflow/design_system/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/design_system/showcase/framework/showcase_controls.dart';

class SurfacePlayground extends StatefulWidget {
  const SurfacePlayground({super.key});
  @override
  State<SurfacePlayground> createState() => _SurfacePlaygroundState();
}

class _SurfacePlaygroundState extends State<SurfacePlayground> {
  var _variant = AppSurfaceVariant.filled;
  var _radius = AppRadius.radiusXl;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _variant = AppSurfaceVariant.filled;
      _radius = AppRadius.radiusXl;
    }),
    preview: AppSurface(
      key: const ValueKey('playground-surface'),
      variant: _variant,
      borderRadius: _radius,
      child: ListTile(
        title: const Text('卡片内容'),
        subtitle: Text('AppSurfaceVariant.${_variant.name}'),
      ),
    ),
    controls: [
      ShowcaseChoice<AppSurfaceVariant>(
        label: '变体',
        property: 'variant',
        value: _variant,
        controlKey: const ValueKey('playground-variant'),
        options: const {
          AppSurfaceVariant.filled: 'filled',
          AppSurfaceVariant.outlined: 'outlined',
        },
        onChanged: (value) => setState(() => _variant = value),
      ),
      ShowcaseSlider(
        label: '圆角',
        property: 'borderRadius',
        controlKey: const ValueKey('playground-radius'),
        value: _radius,
        max: AppSpacing.space48,
        onChanged: (value) => setState(() => _radius = value),
      ),
    ],
  );
}
