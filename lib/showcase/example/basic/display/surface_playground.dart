import 'package:smartflow/showcase/framework/showcase_playground.dart';
import 'package:flutter/material.dart';
import 'package:smartflow/design_system/token/radius.dart';
import 'package:smartflow/design_system/token/spacing.dart';
import 'package:smartflow/design_system/widget/display/app_surface.dart';
import 'package:smartflow/showcase/framework/showcase_controls.dart';

class SurfacePlayground extends StatefulWidget {
  const SurfacePlayground({super.key});
  @override
  State<SurfacePlayground> createState() => _SurfacePlaygroundState();
}

class _SurfacePlaygroundState extends State<SurfacePlayground> {
  var _variant = AppSurfaceVariant.filled;
  var _radius = AppRadius.radiusXl;
  var _interactive = false;
  var _enabled = true;
  var _feedback = AppSurfacePressFeedback.tint;
  var _tapCount = 0;
  @override
  Widget build(BuildContext context) => ShowcasePlayground(
    previewOnPage: true,
    onReset: () => setState(() {
      _variant = AppSurfaceVariant.filled;
      _radius = AppRadius.radiusXl;
      _interactive = false;
      _enabled = true;
      _feedback = AppSurfacePressFeedback.tint;
      _tapCount = 0;
    }),
    preview: AppSurface(
      key: const ValueKey('playground-surface'),
      variant: _variant,
      borderRadius: _radius,
      enabled: _enabled,
      pressFeedback: _feedback,
      onTap: _interactive ? () => setState(() => _tapCount++) : null,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('表面内容'),
            Text('AppSurfaceVariant.${_variant.name}'),
            if (_interactive) Text('已触发 $_tapCount 次'),
          ],
        ),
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
      ShowcaseToggle(
        label: '整块点击',
        property: 'onTap',
        value: _interactive,
        onChanged: (value) => setState(() => _interactive = value),
      ),
      if (_interactive) ...[
        ShowcaseToggle(
          label: '可用',
          property: 'enabled',
          value: _enabled,
          onChanged: (value) => setState(() => _enabled = value),
        ),
        ShowcaseChoice<AppSurfacePressFeedback>(
          label: '按压反馈',
          property: 'pressFeedback',
          value: _feedback,
          options: const {
            AppSurfacePressFeedback.tint: '变色',
            AppSurfacePressFeedback.scale: '轻微缩放',
          },
          onChanged: (value) => setState(() => _feedback = value),
        ),
      ],
    ],
  );
}
